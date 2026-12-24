import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../exceptions/featurama_exception.dart';
import '../../featurama_client.dart';
import '../../installation.dart';
import '../../models/project_config.dart';
import '../../models/support.dart';
import '../images/picked_image.dart';

/// A message on its way to the server.
class OutgoingMessage {
  OutgoingMessage({
    required this.content,
    required this.images,
    required this.identifier,
    required this.deviceInfo,
  });

  /// Stays the same for every retry, so the server never stores duplicates.
  final String clientMessageId = generateUuid();
  final DateTime createdAt = DateTime.now();
  final String content;
  final List<PickedImage> images;
  final String? identifier;
  final Map<String, dynamic> deviceInfo;
  bool failed = false;
}

/// Why the latest refresh did not succeed.
enum SupportProblem { offline, unauthorized, server }

/// Conversation state of one client. It outlives the chat screen, so messages
/// that are still being sent or failed are there when the user comes back.
class SupportChatController extends ChangeNotifier {
  SupportChatController(this.client);

  /// The shared controller of [client].
  factory SupportChatController.of(FeaturamaClient client) =>
      _instances[client] ??= SupportChatController(client);

  static final _instances = Expando<SupportChatController>();

  // Signed image URLs are valid for one hour. Reload before they expire.
  static const _maxThreadAge = Duration(minutes: 50);

  final FeaturamaClient client;

  ProjectConfig? config;
  SupportProblem? problem;
  bool loaded = false;
  String draft = '';
  List<SupportMessage> messages = [];
  final List<OutgoingMessage> outbox = [];

  /// Images of sent messages by client message ID. They avoid a download of
  /// what this device just uploaded.
  final Map<String, List<PickedImage>> sentImages = {};

  String? _cursor;
  DateTime? _loadedAt;
  Future<void>? _refreshing;
  Future<void> _sending = Future.value();

  /// False once the backend says that there is no support chat.
  bool get isAvailable => config?.support.enabled ?? true;

  /// Loads new messages and marks them as read.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    try {
      if (config == null || !isAvailable) config = await client.getConfig();
      if (isAvailable) await _loadMessages();
      problem = null;
    } on UnauthorizedException {
      problem = SupportProblem.unauthorized;
    } on FeaturamException catch (error) {
      if (error is NotFoundException || error is ForbiddenException) {
        config = const ProjectConfig(
          branding: BrandingConfig(showBranding: true),
          emailCollection: 'none',
        );
        problem = null;
      } else {
        problem = error.statusCode == null
            ? SupportProblem.offline
            : SupportProblem.server;
      }
    } catch (_) {
      problem = SupportProblem.server;
    }
    notifyListeners();
  }

  Future<void> _loadMessages() async {
    final now = DateTime.now();
    final reload =
        _cursor == null ||
        _loadedAt == null ||
        now.difference(_loadedAt!) > _maxThreadAge;
    final thread = await client.getSupportConversation(
      after: reload ? null : _cursor,
    );
    _merge(thread.messages);
    _cursor = thread.cursor ?? _cursor;
    if (reload) _loadedAt = now;
    loaded = true;
    if ((thread.conversation?.unreadCount ?? 0) > 0) {
      // The next refresh tries again if this fails.
      client.markSupportRead().ignore();
    }
  }

  static int _byTime(SupportMessage a, SupportMessage b) {
    final order = a.createdAt.compareTo(b.createdAt);
    return order != 0 ? order : a.id.compareTo(b.id);
  }

  void _merge(List<SupportMessage> incoming) {
    if (incoming.isEmpty) return;
    messages = {
      for (final message in messages) message.id: message,
      for (final message in incoming) message.id: message,
    }.values.toList()..sort(_byTime);
    // A response can get lost although the server stored the message.
    for (final message in incoming) {
      outbox.removeWhere((item) {
        if (item.clientMessageId != message.clientMessageId) return false;
        if (item.images.isNotEmpty) {
          sentImages[item.clientMessageId] = item.images;
        }
        return true;
      });
    }
  }

  /// Shows [message] immediately and sends it in the background.
  void send(OutgoingMessage message) {
    outbox.add(message);
    _enqueue(message);
  }

  /// Sends a failed message again.
  void retry(OutgoingMessage message) {
    if (!message.failed) return;
    message.failed = false;
    _enqueue(message);
  }

  void _enqueue(OutgoingMessage message) {
    notifyListeners();
    // One at a time keeps the order the user wrote them in.
    _sending = _sending.then((_) => _deliver(message));
  }

  Future<void> _deliver(OutgoingMessage message) async {
    if (!outbox.contains(message)) return;
    try {
      final result = await client.sendSupportMessage(
        content: message.content.isEmpty ? null : message.content,
        attachmentIds: await uploadImages(client, message.images),
        clientMessageId: message.clientMessageId,
        identifier: message.identifier,
        deviceInfo: message.deviceInfo,
      );
      _merge([result.message]);
      outbox.remove(message);
      problem = null;
    } catch (error) {
      // The server may have dropped images that were uploaded long ago.
      if (error is ValidationException) {
        for (final image in message.images) {
          image.attachmentId = null;
        }
      }
      message.failed = true;
    }
    notifyListeners();
  }
}
