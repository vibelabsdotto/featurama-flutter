import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:featurama/featurama.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';

void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend();
    backend.routes['GET /api/public/requests'] = (_) =>
        (200, pageJson([requestJson('r1')]));
  });

  void enableSupport() {
    backend.routes['GET /api/public/config'] = (_) => (
      200,
      {
        'branding': {'showBranding': true},
        'emailCollection': 'none',
        'support': {'enabled': true},
        'uploads': {'enabled': true},
      },
    );
    backend.routes['GET /api/public/support/conversation'] = (_) => (
      200,
      {
        'conversation': {...conversationJson, 'unreadCount': 2},
        'messages': [
          messageJson('m1', content: 'Frage'),
          messageJson('m2', role: 'developer', content: 'Antwort'),
        ],
        'cursor': 'x',
      },
    );
    backend.routes['POST /api/public/support/read'] = (_) =>
        (200, {'unreadCount': 0});
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('opens the chat from the feedback screen in German, dark, with '
      'large text', (tester) async {
    enableSupport();
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.localeTestValue = const Locale('de', 'AT');
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    // No Scaffold and no localizations, as in a minimal host app.
    await tester.pumpWidget(
      CupertinoApp(
        home: FeaturamaScreen(
          client: backend.client(),
          brightness: Brightness.dark,
        ),
      ),
    );
    await settle(tester);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.text('Frage stellen oder Problem melden'));
    await settle(tester);
    expect(find.text('Frage'), findsOneWidget);
    expect(find.text('Antwort'), findsOneWidget);
    expect(backend.calls('POST /api/public/support/read'), isNotEmpty);

    // Android back returns to the board instead of closing it.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Feature-Anfragen'), findsOneWidget);
  });

  testWidgets('polls only while visible and in foreground', (tester) async {
    enableSupport();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: FeaturamaSupportScreen(client: backend.client()),
      ),
    );
    await settle(tester);
    int polls() => backend.calls('GET /api/public/support/conversation').length;
    expect(polls(), 1);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(polls(), 2);

    navigator.currentState!.push(
      CupertinoPageRoute<void>(builder: (_) => const SizedBox()),
    );
    await tester.pumpAndSettle();
    final covered = polls();
    await tester.pump(const Duration(seconds: 30));
    expect(polls(), covered);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await settle(tester);
    expect(polls(), greaterThan(covered));

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    final paused = polls();
    await tester.pump(const Duration(seconds: 30));
    expect(polls(), paused);
  });

  testWidgets('hides the chat when the backend does not know it', (
    tester,
  ) async {
    backend.routes['GET /api/public/config'] = (_) => (
      200,
      {
        'branding': {'showBranding': true},
      },
    );
    await tester.pumpWidget(
      CupertinoApp(home: FeaturamaScreen(client: backend.client())),
    );
    await settle(tester);
    expect(find.text('Wish r1'), findsOneWidget);
    expect(find.text('Ask a question or report a problem'), findsNothing);
  });

  testWidgets('a tapped notification opens its request', (tester) async {
    enableSupport();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: const SizedBox()),
    );
    final opened = openFeaturamaNotification(
      {'featurama': '{"type":"request_comment","requestId":"r1"}'},
      navigator: navigator.currentState!,
      client: backend.client(),
    );
    expect(opened, isTrue);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text('Comments'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
  });

  testWidgets('shows the review card above an empty list but not on errors', (
    tester,
  ) async {
    backend.routes['GET /api/public/config'] = (_) => (
      200,
      {
        'branding': {'showBranding': true},
        'reviewLinks': {
          'playStoreUrl': 'https://play.google.com/store/apps/details?id=x',
        },
      },
    );
    var done = <Map<String, dynamic>>[];
    var boardStatus = 500;
    backend.routes['GET /api/public/requests'] = (request) =>
        request.options.queryParameters['filter'] == 'done'
        ? (200, pageJson(done))
        : (boardStatus, pageJson([]));
    var reported = 0;
    Future<void> visit() async {
      await tester.pumpWidget(
        CupertinoApp(
          home: FeaturamaScreen(
            key: UniqueKey(),
            client: backend.client(),
            submitterIdentifier: 'me',
            onRequestShipped: (_) => reported++,
          ),
        ),
      );
      await settle(tester);
    }

    await visit();
    done = [requestJson('a', status: 'Done', submitter: 'me')];
    await visit();
    expect(find.text('Rate the app'), findsNothing);
    expect(reported, 0);

    // The failed visit did not use up the card.
    boardStatus = 200;
    await visit();
    expect(find.text('Rate the app'), findsOneWidget);
    expect(find.text(const FeaturamaStrings().empty), findsOneWidget);
    expect(reported, 1);

    await visit();
    expect(find.text('Rate the app'), findsNothing);
  });
}
