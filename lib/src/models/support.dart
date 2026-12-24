import 'featurama_attachment.dart';

/// State of a support conversation.
enum SupportConversationStatus {
  /// The conversation is active.
  open,

  /// The developer closed it. A new user message reopens it.
  closed,
}

/// Author of a support message.
enum SupportMessageRole {
  /// The person using the app.
  user,

  /// The developer or their team.
  developer,
}

/// The single, continuous support conversation of an installation.
class SupportConversation {
  /// Creates a new [SupportConversation].
  const SupportConversation({
    required this.id,
    required this.status,
    required this.unreadCount,
    required this.createdAt,
    this.lastMessageAt,
  });

  /// Creates a [SupportConversation] from a JSON map.
  factory SupportConversation.fromJson(Map<String, dynamic> json) =>
      SupportConversation(
        id: json['id'] as String,
        status: json['status'] == 'closed'
            ? SupportConversationStatus.closed
            : SupportConversationStatus.open,
        unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
        lastMessageAt: DateTime.tryParse(
          json['lastMessageAt'] as String? ?? '',
        ),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  /// Unique identifier of the conversation.
  final String id;

  /// Whether the conversation is open or closed.
  final SupportConversationStatus status;

  /// Developer messages the user has not read yet.
  final int unreadCount;

  /// Time of the latest message.
  final DateTime? lastMessageAt;

  /// Time of the first message.
  final DateTime createdAt;
}

/// A message in a support conversation.
class SupportMessage {
  /// Creates a new [SupportMessage].
  const SupportMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.attachments = const [],
    this.clientMessageId,
  });

  /// Creates a [SupportMessage] from a JSON map.
  factory SupportMessage.fromJson(Map<String, dynamic> json) => SupportMessage(
    id: json['id'] as String,
    role: json['role'] == 'developer'
        ? SupportMessageRole.developer
        : SupportMessageRole.user,
    content: json['content'] as String? ?? '',
    attachments: FeaturamaAttachment.listFromJson(json['attachments']),
    clientMessageId: json['clientMessageId'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  /// Unique identifier of the message.
  final String id;

  /// Who wrote the message.
  final SupportMessageRole role;

  /// Message text. Empty for messages that only contain images.
  final String content;

  /// Images sent with the message.
  final List<FeaturamaAttachment> attachments;

  /// The identifier the sending client chose, if any.
  final String? clientMessageId;

  /// Time the server received the message.
  final DateTime createdAt;
}

/// The conversation together with a page of its messages.
class SupportThread {
  /// Creates a new [SupportThread].
  const SupportThread({required this.messages, this.conversation, this.cursor});

  /// Creates a [SupportThread] from a JSON map.
  factory SupportThread.fromJson(Map<String, dynamic> json) => SupportThread(
    conversation: json['conversation'] is Map<String, dynamic>
        ? SupportConversation.fromJson(
            json['conversation'] as Map<String, dynamic>,
          )
        : null,
    messages: [
      for (final item in json['messages'] as List<dynamic>? ?? const [])
        SupportMessage.fromJson(item as Map<String, dynamic>),
    ],
    cursor: json['cursor'] as String?,
  );

  /// The conversation, or null before the first message.
  final SupportConversation? conversation;

  /// Messages, oldest first.
  final List<SupportMessage> messages;

  /// Pass this as `after` to receive only newer messages.
  final String? cursor;
}
