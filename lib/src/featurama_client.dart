import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'exceptions/featurama_exception.dart';
import 'installation.dart';
import 'models/create_request_dto.dart';
import 'models/comment.dart';
import 'models/feature_request.dart';
import 'models/featurama_user.dart';
import 'models/paginated_response.dart';
import 'models/project_config.dart';
import 'models/push.dart';
import 'models/support.dart';
import 'models/update_request_dto.dart';
import 'platform/platform.dart'
    if (dart.library.ui) 'platform/platform_flutter.dart';

/// Asks for the push permission and returns the device token, or null when the
/// user declined.
typedef FeaturamaPushTokenRequest = Future<FeaturamaPushToken?> Function();

const _pushRequestedKey = 'featurama_push_requested';

/// Client for interacting with the Featurama API.
///
/// This client provides methods to manage feature requests, including
/// creating, updating, listing, and voting on requests.
///
/// Example:
/// ```dart
/// final client = FeaturamaClient(
///   apiKey: 'fm_li...re',
/// );
///
/// // Get feature requests
/// final response = await client.getRequests();
/// print('Found ${response.totalCount} requests');
///
/// // Create a new request
/// final request = await client.createRequest(
///   CreateRequestDto(
///     title: 'Dark mode support',
///     description: 'Please add dark mode to the app',
///     submitterIdentifier: 'user_123',
///   ),
/// );
/// ```
class FeaturamaClient {
  /// Current hosted API origin. Keys are specific to their issuing backend.
  static const defaultBaseUrl = 'https://newapi.featurama.app';

  /// Creates a new [FeaturamaClient].
  ///
  /// The [apiKey] must be a nonempty, whitespace-free project SDK key.
  /// No prefix or length is imposed; the issuing backend validates the key.
  ///
  /// The [baseUrl] is an HTTPS backend origin without an API path, credentials,
  /// query or fragment. HTTP is allowed only for loopback development. For a
  /// legacy key, explicitly use `https://api.featurama.app`. Changing the origin
  /// does not migrate keys or project data. Invalid input throws [ArgumentError]
  /// without including the supplied value.
  ///
  /// An optional [dio] remains caller-owned and is never reconfigured. Its
  /// adapters and interceptors must honor `followRedirects: false`, must not
  /// retarget requests and must not log the `X-Api-Key` header. In browsers
  /// redirects are handled by the browser itself.
  ///
  /// [onRequestPushToken] runs once per installation, right after the first
  /// support message or feature request was sent. That is the moment to show
  /// the push permission prompt. Return the token and the SDK registers it.
  /// Omit it when your app registers tokens with [registerPushToken] itself.
  FeaturamaClient({
    required String apiKey,
    String baseUrl = defaultBaseUrl,
    Dio? dio,
    this.onRequestPushToken,
  }) : _apiKey = validateApiKey(apiKey),
       _baseUrl = validateBaseUrl(baseUrl),
       _dio = dio ?? _createDio(),
       _ownsDio = dio == null;

  /// Validates a project key without changing it or including it in errors.
  static String validateApiKey(String apiKey) {
    if (apiKey.isEmpty ||
        apiKey.codeUnits.any((code) => code < 0x21 || code > 0x7e)) {
      throw ArgumentError(
        'apiKey must be a nonempty project SDK key without whitespace or '
        'control characters. Copy it from the selected backend.',
      );
    }
    return apiKey;
  }

  /// Validates a backend origin, accepting an optional trailing slash.
  static String validateBaseUrl(String baseUrl) {
    final uri = Uri.tryParse(baseUrl);
    if (!RegExp(r'^https?://[^/?#\\%@]+/?$').hasMatch(baseUrl) ||
        baseUrl.codeUnits.any((code) => code <= 0x20 || code >= 0x7f) ||
        uri == null ||
        !uri.hasAuthority ||
        baseUrl.endsWith(':') ||
        baseUrl.endsWith(':/') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.port < 1 ||
        uri.port > 65535) {
      throw ArgumentError(
        'baseUrl must be a backend origin such as https://newapi.featurama.app, '
        'without credentials, an API path, query or fragment.',
      );
    }
    if (uri.scheme == 'http' &&
        uri.host != 'localhost' &&
        uri.host != '127.0.0.1' &&
        uri.host != '::1') {
      throw ArgumentError(
        'baseUrl must use HTTPS. HTTP is allowed only for localhost, '
        '127.0.0.1 or [::1] development servers.',
      );
    }
    return uri.origin;
  }

  static Dio _createDio() => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  /// Called when the push permission prompt belongs on screen.
  final FeaturamaPushTokenRequest? onRequestPushToken;

  final Dio _dio;
  final bool _ownsDio;
  final String _apiKey;
  final String _baseUrl;
  bool _closed = false;
  String? _identifier;
  Map<String, Object?>? _pendingUser;
  Future<void> _userQueue = Future.value();
  bool _requestingPush = false;

  // Never mutate an injected transport: multiple projects may share it.
  String _url(String path) {
    if (_closed) throw StateError('FeaturamaClient is closed');
    return '$_baseUrl$path';
  }

  Options get _options => Options(
    headers: {'X-Api-Key': _apiKey, 'Content-Type': 'application/json'},
    responseType: ResponseType.json,
    // Keep SDK status handling reliable even with custom Dio defaults.
    validateStatus: (status) => status != null && status >= 200 && status < 300,
    followRedirects: false,
    maxRedirects: 0,
  );

  /// Retrieves a paginated list of feature requests.
  ///
  /// The [page] parameter specifies which page to retrieve (1-indexed).
  /// The [pageSize] parameter specifies how many items per page.
  ///
  /// Throws [FeaturamException] if the request fails.
  Future<PaginatedResponse<FeatureRequest>> getRequests({
    int page = 1,
    int pageSize = 20,
    String? filter,
    String? submitterIdentifier,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        _url('/api/public/requests'),
        options: _options,
        queryParameters: {
          'page': page,
          'pageSize': pageSize,
          'filter': ?filter,
          'submitterIdentifier': ?submitterIdentifier,
        },
      );

      return PaginatedResponse.fromJson(
        response.data!,
        FeatureRequest.fromJson,
      );
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Creates a new feature request.
  ///
  /// The [dto] contains the title, description, and submitter identifier
  /// for the new request.
  ///
  /// Returns the created [FeatureRequest].
  ///
  /// Throws [FeaturamException] if the request fails.
  Future<FeatureRequest> createRequest(CreateRequestDto dto) async {
    _retryIdentify();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        _url('/api/public/requests'),
        options: dto.attachmentIds.isEmpty ? _options : await _tokenOptions(),
        data: dto.toJson(),
      );

      final request = FeatureRequest.fromJson(response.data!);
      unawaited(_requestPushToken(dto.submitterIdentifier));
      return request;
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Updates an existing feature request.
  ///
  /// The [id] is the unique identifier of the request to update.
  /// The [dto] contains the new title and description.
  /// The [submitterIdentifier] must match the original submitter to authorize
  /// the update.
  ///
  /// Returns the updated [FeatureRequest].
  ///
  /// Throws [NotFoundException] if the request doesn't exist.
  /// Throws [ForbiddenException] if the submitter does not match.
  /// Throws [FeaturamException] for other errors.
  Future<FeatureRequest> updateRequest(
    String id,
    UpdateRequestDto dto,
    String submitterIdentifier,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        _url('/api/public/requests/${Uri.encodeComponent(id)}'),
        options: _options,
        data: dto.toJson(),
        queryParameters: {'submitterIdentifier': submitterIdentifier},
      );

      return FeatureRequest.fromJson(response.data!);
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Adds a vote to a feature request.
  ///
  /// The [requestId] is the unique identifier of the request to vote on.
  /// The [voterIdentifier] is a unique identifier for the voter (e.g., user ID).
  ///
  /// Returns the updated [FeatureRequest] with the new vote count.
  ///
  /// Throws [ConflictException] if the voter has already voted on this request.
  /// Throws [NotFoundException] if the request doesn't exist.
  /// Throws [FeaturamException] for other errors.
  Future<FeatureRequest> vote(String requestId, String voterIdentifier) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        _url('/api/public/requests/${Uri.encodeComponent(requestId)}/vote'),
        options: _options,
        data: {'voterIdentifier': voterIdentifier},
      );

      return FeatureRequest.fromJson(response.data!);
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Removes a vote from a feature request.
  ///
  /// The [requestId] is the unique identifier of the request to remove the
  /// vote from.
  /// The [voterIdentifier] is the unique identifier of the voter who previously
  /// voted.
  ///
  /// Returns the updated [FeatureRequest] with the new vote count.
  ///
  /// Throws [NotFoundException] if the request or vote doesn't exist.
  /// Throws [FeaturamException] for other errors.
  Future<FeatureRequest> removeVote(
    String requestId,
    String voterIdentifier,
  ) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        _url('/api/public/requests/${Uri.encodeComponent(requestId)}/vote'),
        options: _options,
        data: {'voterIdentifier': voterIdentifier},
      );

      return FeatureRequest.fromJson(response.data!);
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Toggles a vote on a feature request.
  ///
  /// If the user has not voted, adds a vote. If already voted (409 Conflict),
  /// removes the vote instead.
  Future<FeatureRequest> toggleVote(
    String requestId,
    String voterIdentifier,
  ) async {
    try {
      return await vote(requestId, voterIdentifier);
    } on ConflictException {
      return removeVote(requestId, voterIdentifier);
    }
  }

  /// Fetches the project configuration (branding, email, support, uploads).
  ///
  /// Returns the [ProjectConfig] for the current project.
  ///
  /// Throws [FeaturamException] if the request fails.
  Future<ProjectConfig> getConfig() async {
    _retryIdentify();
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        _url('/api/public/config'),
        options: _options,
      );

      return ProjectConfig.fromJson(response.data!);
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Lists discussion comments in chronological order.
  Future<List<Comment>> getComments(String requestId) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        _url('/api/public/requests/${Uri.encodeComponent(requestId)}/comments'),
        options: _options,
      );
      return response.data!
          .map((item) => Comment.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Adds a comment. Pending requests accept comments only from their submitter.
  Future<Comment> addComment(
    String requestId, {
    required String content,
    required String authorIdentifier,
    String? authorName,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        _url('/api/public/requests/${Uri.encodeComponent(requestId)}/comments'),
        options: _options,
        data: {
          'content': content,
          'authorIdentifier': authorIdentifier,
          'authorName': ?authorName,
        },
      );
      return Comment.fromJson(response.data!);
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Adds a vote to a comment; duplicate votes throw [ConflictException].
  Future<Comment> voteComment(
    String requestId,
    String commentId,
    String voterIdentifier,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        _url(
          '/api/public/requests/${Uri.encodeComponent(requestId)}/comments/${Uri.encodeComponent(commentId)}/vote',
        ),
        options: _options,
        data: {'voterIdentifier': voterIdentifier},
      );
      return Comment.fromJson(response.data!);
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Removes a comment vote; missing votes throw [NotFoundException].
  Future<Comment> removeCommentVote(
    String requestId,
    String commentId,
    String voterIdentifier,
  ) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        _url(
          '/api/public/requests/${Uri.encodeComponent(requestId)}/comments/${Uri.encodeComponent(commentId)}/vote',
        ),
        options: _options,
        data: {'voterIdentifier': voterIdentifier},
      );
      return Comment.fromJson(response.data!);
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Adds a comment vote, or removes it when the API reports a duplicate.
  Future<Comment> toggleCommentVote(
    String requestId,
    String commentId,
    String voterIdentifier,
  ) async {
    try {
      return await voteComment(requestId, commentId, voterIdentifier);
    } on ConflictException {
      return removeCommentVote(requestId, commentId, voterIdentifier);
    }
  }

  Future<Options> _tokenOptions() async {
    final options = _options;
    options.headers!['X-Featurama-User-Token'] = await getOrCreateUserToken();
    return options;
  }

  /// The identifier used for requests, votes and support messages.
  ///
  /// Returns the value passed to [identify], or a persisted anonymous device
  /// identifier.
  Future<String> currentIdentifier() async =>
      _identifier ?? await getOrCreateDeviceIdentifier();

  /// Tells the developer who is using the app and whether they pay.
  ///
  /// Call it at app start and whenever something changes. Pass the user ID of
  /// your app as [identifier]; without it the anonymous device identifier is
  /// used. The screens pick the identifier up automatically.
  ///
  /// Omitted fields stay unchanged on the server. List fields in [clear] to
  /// remove their value. [attributes] replaces all previous attributes and
  /// accepts up to 20 string, number or boolean values. [customerId] is your
  /// RevenueCat, Superwall, Adapty or Stripe customer.
  ///
  /// Returns the stored user. Network and server failures return null and are
  /// retried with the next SDK call. Throws [ValidationException] when the
  /// backend rejects a value.
  Future<FeaturamaUser?> identify({
    String? identifier,
    bool? isPaying,
    String? plan,
    String? customerId,
    String? name,
    String? email,
    Map<String, Object>? attributes,
    Set<FeaturamaUserField> clear = const {},
  }) {
    if (identifier != null) {
      if (identifier.trim().isEmpty) {
        throw ArgumentError('identifier must not be empty');
      }
      // Never carry unsent values of one user over to the next one.
      if (_identifier != null && _identifier != identifier) _pendingUser = null;
      _identifier = identifier;
    }
    _pendingUser = {
      ...?_pendingUser,
      for (final field in clear) field.name: null,
      'isPaying': ?isPaying,
      'plan': ?plan,
      'customerId': ?customerId,
      'name': ?name,
      'email': ?email,
      'attributes': ?attributes,
    };
    return _sendPendingUser();
  }

  // One request at a time, so an older value never overwrites a newer one.
  Future<FeaturamaUser?> _sendPendingUser() {
    final result = _userQueue.then((_) async {
      final fields = _pendingUser;
      if (fields == null || _closed) return null;
      try {
        final response = await _dio.put<Map<String, dynamic>>(
          _url('/api/public/user'),
          options: await _tokenOptions(),
          data: {'identifier': await currentIdentifier(), ...fields},
        );
        if (identical(_pendingUser, fields)) _pendingUser = null;
        return FeaturamaUser.fromJson(response.data!);
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        // An older backend does not know this endpoint.
        final rejected = status == 400 || status == 404;
        if (rejected && identical(_pendingUser, fields)) _pendingUser = null;
        if (status == 400 || status == 401 || status == 403) {
          throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
        }
        return null;
      }
    });
    _userQueue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  void _retryIdentify() {
    if (_pendingUser != null) _sendPendingUser().ignore();
  }

  /// Uploads an image and returns its attachment ID.
  ///
  /// Pass the ID to [sendSupportMessage] or [CreateRequestDto.attachmentIds].
  /// The [contentType] must be one of [UploadsConfig.contentTypes]. The
  /// built-in screens scale images down before uploading, this method does not.
  ///
  /// Throws [FeaturamException] if the upload fails.
  Future<String> uploadImage(
    Uint8List bytes, {
    required String contentType,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        _url('/api/public/uploads'),
        options: await _tokenOptions(),
        data: {'contentType': contentType, 'sizeBytes': bytes.length},
      );
      final upload = response.data!;
      await _dio.requestUri<void>(
        Uri.parse(upload['uploadUrl'] as String),
        data: bytes,
        options: Options(
          method: upload['method'] as String? ?? 'PUT',
          headers: Map<String, dynamic>.of(
            upload['headers'] as Map<String, dynamic>? ?? const {},
          ),
          contentType: contentType,
          validateStatus: _options.validateStatus,
          followRedirects: false,
          maxRedirects: 0,
        ),
      );
      return upload['attachmentId'] as String;
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Loads the support conversation of this installation.
  ///
  /// Returns the latest 100 messages, or only newer ones when [after] is the
  /// cursor of an earlier response. Loading does not mark messages as read.
  ///
  /// Throws [NotFoundException] when the backend has no support chat.
  Future<SupportThread> getSupportConversation({String? after}) async {
    _retryIdentify();
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        _url('/api/public/support/conversation'),
        options: await _tokenOptions(),
        queryParameters: {'after': ?after},
      );
      return SupportThread.fromJson(response.data!);
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Sends a support message with text, images or both.
  ///
  /// Reuse the same [clientMessageId] when you retry a failed message: the
  /// backend then returns the existing message instead of a duplicate. The
  /// first message starts the conversation, a later one reopens it.
  ///
  /// Throws [ForbiddenException] when support is switched off.
  Future<({SupportConversation conversation, SupportMessage message})>
  sendSupportMessage({
    String? content,
    List<String> attachmentIds = const [],
    String? clientMessageId,
    String? identifier,
    String? email,
    Map<String, dynamic>? deviceInfo,
  }) async {
    _retryIdentify();
    final author = identifier ?? await currentIdentifier();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        _url('/api/public/support/messages'),
        options: await _tokenOptions(),
        data: {
          'identifier': author,
          'content': ?content,
          if (attachmentIds.isNotEmpty) 'attachmentIds': attachmentIds,
          'clientMessageId': clientMessageId ?? generateUuid(),
          'email': ?email,
          'deviceInfo': ?deviceInfo,
        },
      );
      final data = response.data!;
      final result = (
        conversation: SupportConversation.fromJson(
          data['conversation'] as Map<String, dynamic>,
        ),
        message: SupportMessage.fromJson(
          data['message'] as Map<String, dynamic>,
        ),
      );
      unawaited(_requestPushToken(author));
      return result;
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Marks all developer messages as read.
  Future<void> markSupportRead() async {
    try {
      await _dio.post<Map<String, dynamic>>(
        _url('/api/public/support/read'),
        options: await _tokenOptions(),
        data: const <String, dynamic>{},
      );
    } on DioException catch (e) {
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Number of developer messages the user has not read, for a badge.
  ///
  /// Returns 0 when the backend has no support chat or it is switched off.
  Future<int> getUnreadSupportCount() async {
    try {
      return (await getSupportConversation()).conversation?.unreadCount ?? 0;
    } on NotFoundException {
      return 0;
    } on ForbiddenException {
      return 0;
    }
  }

  /// Registers a push token of this installation.
  ///
  /// Call it when the token changes, and at app start when the permission is
  /// already granted. The [locale] selects the language of generated texts and
  /// defaults to the device language. Returns false when the backend does not
  /// support push notifications.
  Future<bool> registerPushToken(
    FeaturamaPushToken token, {
    String? locale,
    String? identifier,
  }) async {
    _retryIdentify();
    try {
      await _dio.put<Map<String, dynamic>>(
        _url('/api/public/push-token'),
        options: await _tokenOptions(),
        data: {
          'identifier': identifier ?? await currentIdentifier(),
          'provider': token.provider.name,
          'token': token.token,
          'environment': ?token.environment?.name,
          'locale': ?(locale ?? deviceLocale),
        },
      );
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return false;
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  /// Stops push notifications to this installation, for example on logout.
  Future<void> removePushToken(FeaturamaPushProvider provider) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        _url('/api/public/push-token'),
        options: await _tokenOptions(),
        data: {'provider': provider.name},
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return;
      throw FeaturamException.fromDioError(e, baseUrl: _baseUrl);
    }
  }

  Future<void> _requestPushToken(String identifier) async {
    final request = onRequestPushToken;
    if (request == null || _requestingPush) return;
    _requestingPush = true;
    try {
      if (await readValue(_pushRequestedKey) != null) return;
      final token = await request();
      if (token != null) await registerPushToken(token, identifier: identifier);
      await writeValue(_pushRequestedKey, 'true');
    } catch (_) {
      // Push is optional. The next message or request tries again.
    } finally {
      _requestingPush = false;
    }
  }

  /// Closes this client. An injected Dio remains owned by the caller.
  void close() {
    if (_closed) return;
    _closed = true;
    if (_ownsDio) _dio.close();
  }
}
