import 'package:featurama/client.dart';
import 'package:featurama/src/ui/utils/shipped_review.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';

void main() {
  late FakeBackend backend;
  late FeaturamaClient client;
  final start = DateTime(2026, 12, 24);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend();
    client = backend.client();
  });

  Map<String, dynamic> done(
    String id, {
    bool own = false,
    bool voted = false,
  }) => requestJson(
    id,
    status: 'Done',
    submitter: own ? 'me' : '',
    hasVoted: voted,
  );

  Future<ShippedRequest?> visit(
    List<Map<String, dynamic>> items, {
    int day = 0,
    bool canNotify = true,
    bool visible = true,
  }) async {
    backend.routes['GET /api/public/requests'] = (_) => (200, pageJson(items));
    final now = start.add(Duration(days: day));
    final shipped = await findShippedRequest(
      client,
      'me',
      canNotify: canNotify,
      now: now,
    );
    if (shipped != null && visible) {
      await markShippedShown(shipped.request.id, now: now);
    }
    return shipped;
  }

  test('first visit is only a baseline', () async {
    expect(await visit([done('a', own: true)]), isNull);
    expect(await visit([done('a', own: true)]), isNull);
  });

  test('prefers the own wish and ignores wishes of others', () async {
    await visit([]);
    final shipped = await visit([
      done('other'),
      done('voted', voted: true),
      done('own', own: true),
    ]);
    expect(shipped!.request.id, 'own');
    expect(shipped.isOwn, isTrue);
  });

  test('shows at most one card in 90 days', () async {
    await visit([]);
    final a = done('a', voted: true);
    final b = done('b', own: true);
    final c = done('c', own: true);
    expect((await visit([a]))!.isOwn, isFalse);
    expect(await visit([a, b], day: 89), isNull);
    // "b" was seen while the limit was active and never comes back.
    expect((await visit([a, b, c], day: 90))!.request.id, 'c');
    expect(await visit([a, b, c], day: 200), isNull);
  });

  test('offers a card again that nobody saw', () async {
    await visit([]);
    final a = done('a', own: true);
    expect((await visit([a], visible: false))!.request.id, 'a');
    expect((await visit([a], day: 1))!.request.id, 'a');
    expect(await visit([a], day: 200), isNull);
  });

  test('does not use up the limit without a link or callback', () async {
    await visit([]);
    expect(await visit([done('a', own: true)], canNotify: false), isNull);
    final shipped = await visit([
      done('a', own: true),
      done('b', own: true),
    ], day: 1);
    expect(shipped!.request.id, 'b');
  });

  test('opens the review page of the running platform only', () {
    const links = ReviewLinksConfig(
      appStoreUrl: 'https://apps.apple.com/app/id1?mt=8',
      playStoreUrl: 'https://play.google.com/store/apps/details?id=x',
    );
    expect(
      storeReviewUrl(links, TargetPlatform.iOS),
      'https://apps.apple.com/app/id1?mt=8&action=write-review',
    );
    expect(storeReviewUrl(links, TargetPlatform.android), links.playStoreUrl);
    expect(storeReviewUrl(links, TargetPlatform.macOS), isNull);
    expect(storeReviewUrl(null, TargetPlatform.android), isNull);
    expect(
      storeReviewUrl(
        const ReviewLinksConfig(playStoreUrl: 'https://evil.example/app'),
        TargetPlatform.android,
      ),
      isNull,
    );
  });
}
