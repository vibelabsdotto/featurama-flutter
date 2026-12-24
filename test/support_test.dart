import 'package:featurama/featurama.dart';
import 'package:featurama/src/ui/images/picked_image.dart';
import 'package:featurama/src/ui/support/support_chat_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';

const _messages = 'POST /api/public/support/messages';
const _conversation = 'GET /api/public/support/conversation';
const _user = 'PUT /api/public/user';
const _push = 'PUT /api/public/push-token';

void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend();
  });

  Reply accept(RecordedRequest request) => (
    201,
    {
      'conversation': conversationJson,
      'message': messageJson(
        'm1',
        content: request.json['content'] as String? ?? '',
        clientMessageId: request.json['clientMessageId'] as String,
      ),
    },
  );

  group('user token', () {
    test('is created once and survives a restart', () async {
      backend.routes[_messages] = accept;
      // Two first uses at the same time must agree on one token.
      await Future.wait([
        backend.client().sendSupportMessage(content: 'a'),
        backend.client().sendSupportMessage(content: 'b'),
      ]);
      final token = backend.requests.first.userToken! as String;
      expect(token, matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));

      // Forget everything in memory and keep only what was persisted.
      final prefs = await SharedPreferences.getInstance();
      SharedPreferences.setMockInitialValues({
        for (final key in prefs.getKeys()) key: prefs.get(key)!,
      });
      await backend.client().sendSupportMessage(content: 'c');
      expect({for (final r in backend.requests) r.userToken}, {token});
      expect(
        {for (final r in backend.requests) r.json['identifier']},
        {backend.requests.first.json['identifier']},
      );
    });

    test('is not sent to endpoints that do not need it', () async {
      backend.routes['GET /api/public/requests'] = (_) => (200, pageJson([]));
      await backend.client().getRequests();
      expect(backend.requests.single.userToken, isNull);
    });
  });

  group('sending', () {
    OutgoingMessage message([List<PickedImage> images = const []]) =>
        OutgoingMessage(
          content: 'Help',
          images: images,
          identifier: null,
          deviceInfo: const {},
        );

    test('retry keeps the message ID and does not upload twice', () async {
      var uploads = 0;
      backend.routes['POST /api/public/uploads'] = (_) => (
        201,
        {
          'attachmentId': 'a${++uploads}',
          'uploadUrl': 'https://storage.example.test/image',
          'method': 'PUT',
          'headers': {'Content-Type': 'image/jpeg'},
        },
      );
      backend.routes['PUT /image'] = (_) => (200, null);
      backend.routes[_messages] = (_) => (500, {'message': 'Try later'});
      final controller = SupportChatController(backend.client());
      final outgoing = message([PickedImage(Uint8List(3), 'image/jpeg')]);

      controller.send(outgoing);
      await pumpEventQueue();
      expect(outgoing.failed, isTrue);
      expect(controller.outbox, [outgoing]);
      final stored = backend.calls('PUT /image').single;
      expect(stored.options.headers.containsKey('X-Api-Key'), isFalse);
      expect(stored.userToken, isNull);

      backend.routes[_messages] = accept;
      controller.retry(outgoing);
      await pumpEventQueue();
      expect(controller.outbox, isEmpty);
      expect(controller.messages, hasLength(1));
      expect(uploads, 1);
      final sent = backend.calls(_messages).toList();
      expect(sent, hasLength(2));
      expect(sent[0].json['clientMessageId'], sent[1].json['clientMessageId']);
      expect(sent[1].json['attachmentIds'], ['a1']);
    });

    test('a lost response does not leave a duplicate', () async {
      final controller = SupportChatController(backend.client());
      final outgoing = message();
      backend.offline = true;
      controller.send(outgoing);
      await pumpEventQueue();
      expect(outgoing.failed, isTrue);

      backend.offline = false;
      backend.routes['GET /api/public/config'] = (_) => (
        200,
        {
          'branding': {'showBranding': true},
          'support': {'enabled': true},
        },
      );
      backend.routes[_conversation] = (_) => (
        200,
        {
          'conversation': conversationJson,
          'messages': [
            messageJson('m1', clientMessageId: outgoing.clientMessageId),
          ],
          'cursor': 'x',
        },
      );
      await controller.refresh();
      expect(controller.outbox, isEmpty);
      expect(controller.messages.single.id, 'm1');
      await controller.refresh();
      expect(controller.messages, hasLength(1));
      final last = backend.calls(_conversation).last;
      expect(last.options.queryParameters['after'], 'x');
    });
  });

  group('identify', () {
    test('sends failed values with the next call', () async {
      final client = backend.client();
      backend.offline = true;
      expect(await client.identify(identifier: 'u1', isPaying: true), isNull);

      backend.offline = false;
      backend.routes[_user] = (request) => (200, request.json);
      final user = await client.identify(
        plan: 'pro',
        clear: {FeaturamaUserField.email},
      );
      expect(user!.plan, 'pro');
      expect(backend.requests.last.json, {
        'identifier': 'u1',
        'isPaying': true,
        'email': null,
        'plan': 'pro',
      });
      expect(await client.currentIdentifier(), 'u1');
    });

    test('never mixes unsent values of two users', () async {
      final client = backend.client();
      backend.offline = true;
      await client.identify(identifier: 'u1', isPaying: true);
      backend.offline = false;
      backend.routes[_user] = (request) => (200, request.json);
      await client.identify(identifier: 'u2', name: 'Kim');
      expect(backend.requests.last.json, {'identifier': 'u2', 'name': 'Kim'});
    });
  });

  group('push', () {
    test('asks once, after the first successful message', () async {
      var asked = 0;
      FeaturamaClient create() => backend.client(
        onRequestPushToken: () async {
          asked++;
          return const FeaturamaPushToken.fcm('token');
        },
      );
      final client = create();
      await expectLater(
        client.sendSupportMessage(content: 'a'),
        throwsA(isA<NotFoundException>()),
      );
      await pumpEventQueue();
      expect(asked, 0);

      backend.routes[_messages] = accept;
      backend.routes[_push] = (_) => (200, {'registered': true});
      await client.sendSupportMessage(content: 'b');
      await pumpEventQueue();
      await client.sendSupportMessage(content: 'c');
      await create().sendSupportMessage(content: 'd');
      await pumpEventQueue();
      expect(asked, 1);
      final registered = backend.calls(_push).single.json;
      expect(registered['provider'], 'fcm');
      expect(registered['token'], 'token');
      expect(registered.containsKey('environment'), isFalse);
    });

    test('reads FCM and APNs payloads and ignores others', () {
      final fcm = FeaturamaNotification.tryParse({
        'featurama': '{"type":"request_status","requestId":"r1"}',
      });
      expect(fcm!.type, FeaturamaNotificationType.requestStatus);
      expect(fcm.requestId, 'r1');
      final apns = FeaturamaNotification.tryParse({
        'featurama': {'type': 'support_reply', 'conversationId': 'c1'},
      });
      expect(apns!.conversationId, 'c1');
      expect(FeaturamaNotification.tryParse({'featurama': 'x'}), isNull);
      expect(FeaturamaNotification.tryParse({'other': '1'}), isNull);
    });
  });

  test('works with a backend that knows none of the new endpoints', () async {
    backend.routes['GET /api/public/config'] = (_) => (
      200,
      {
        'branding': {'showBranding': true},
        'emailCollection': 'none',
      },
    );
    backend.routes['POST /api/public/requests'] = (request) =>
        (201, requestJson('r1'));
    final client = backend.client();
    final config = await client.getConfig();
    expect(config.support.enabled, isFalse);
    expect(config.uploads.enabled, isFalse);
    expect(await client.getUnreadSupportCount(), 0);
    expect(await client.identify(isPaying: true), isNull);
    expect(
      await client.registerPushToken(const FeaturamaPushToken.fcm('t')),
      isFalse,
    );
    await client.removePushToken(FeaturamaPushProvider.fcm);
    final request = await client.createRequest(
      const CreateRequestDto(
        title: 'Title',
        description: 'Description',
        submitterIdentifier: 'u1',
      ),
    );
    expect(request.attachments, isEmpty);
    expect(backend.requests.last.userToken, isNull);
    // The rejected identify call must not be repeated forever.
    expect(backend.calls(_user), hasLength(1));
  });
}
