import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:featurama/featurama.dart';

class RecordedRequest {
  RecordedRequest(this.options, this.body);
  final RequestOptions options;
  final Object? body;

  String get route => '${options.method} ${options.uri.path}';
  Map<String, dynamic> get json => body! as Map<String, dynamic>;
  Object? get userToken => options.headers['X-Featurama-User-Token'];
}

typedef Reply = (int status, Object? json);

/// In-memory backend. Unknown routes answer 404 like an older backend.
class FakeBackend implements HttpClientAdapter {
  final routes = <String, Reply Function(RecordedRequest request)>{};
  final requests = <RecordedRequest>[];
  bool offline = false;

  FeaturamaClient client({FeaturamaPushTokenRequest? onRequestPushToken}) =>
      FeaturamaClient(
        apiKey: 'fm_live_test',
        baseUrl: 'https://api.example.test',
        dio: Dio()..httpClientAdapter = this,
        onRequestPushToken: onRequestPushToken,
      );

  Iterable<RecordedRequest> calls(String route) =>
      requests.where((request) => request.route == route);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = [
      await for (final chunk
          in requestStream ?? const Stream<Uint8List>.empty())
        ...chunk,
    ];
    final request = RecordedRequest(
      options,
      bytes.isEmpty || options.data is Uint8List
          ? null
          : jsonDecode(utf8.decode(bytes)),
    );
    requests.add(request);
    if (offline) throw Exception('No connection');
    final (status, json) =
        routes[request.route]?.call(request) ??
        (404, {'message': 'Cannot find ${request.route}'});
    return ResponseBody.fromString(
      jsonEncode(json),
      status,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const conversationJson = {
  'id': 'c1',
  'status': 'open',
  'unreadCount': 0,
  'lastMessageAt': '2026-12-24T10:00:00.000Z',
  'createdAt': '2026-12-24T10:00:00.000Z',
};

Map<String, dynamic> messageJson(
  String id, {
  String role = 'user',
  String content = 'Hello',
  String? clientMessageId,
  String createdAt = '2026-12-24T10:00:00.000Z',
}) => {
  'id': id,
  'role': role,
  'content': content,
  'attachments': <Object>[],
  'clientMessageId': clientMessageId,
  'createdAt': createdAt,
};

Map<String, dynamic> requestJson(
  String id, {
  String status = 'Requested',
  String submitter = '',
  bool hasVoted = false,
}) => {
  'id': id,
  'projectId': 'p1',
  'title': 'Wish $id',
  'description': 'Description',
  'status': status,
  'source': 'SDK',
  'voteCount': 1,
  'submitterIdentifier': submitter,
  'createdAt': '2026-12-24T10:00:00.000Z',
  'isApproved': true,
  'hasVoted': hasVoted,
};

Map<String, dynamic> pageJson(List<Map<String, dynamic>> items) => {
  'items': items,
  'totalCount': items.length,
  'page': 1,
  'pageSize': 20,
};
