import 'dart:async';

import 'package:featurama/featurama.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'screens/settings_screen.dart';

const _accent = Color(0xFF6366F1);

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Featurama Example',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _accent),
    darkTheme: ThemeData(colorSchemeSeed: _accent, brightness: Brightness.dark),
    home: const HomeScreen(),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  FeaturamaClient? _client;
  bool _isPaying = false;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _createClient();
  }

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  void _createClient() {
    _client?.close();
    _client = Config.apiKey.isEmpty
        ? null
        : FeaturamaClient(
            apiKey: Config.apiKey,
            baseUrl: Config.baseUrl,
            onRequestPushToken: _requestPushToken,
          );
    if (_client == null) return;
    // Identify at every start. Failed calls are repeated automatically.
    unawaited(_identify());
    unawaited(_loadUnread());
  }

  Future<void> _identify() async {
    await _client!.identify(
      isPaying: _isPaying,
      plan: _isPaying ? 'pro_yearly' : 'free',
      attributes: {'source': 'example'},
    );
  }

  /// Runs once, right after the first message or feature request was sent.
  /// With Firebase, call `requestPermission` and `getToken` here.
  Future<FeaturamaPushToken?> _requestPushToken() async {
    _show('Now is the time for the push permission prompt.');
    return Config.pushToken.isEmpty
        ? null
        : const FeaturamaPushToken.fcm(Config.pushToken);
  }

  Future<void> _loadUnread() async {
    try {
      final count = await _client!.getUnreadSupportCount();
      if (mounted) setState(() => _unread = count);
    } on FeaturamaException catch (error) {
      _show(error.message);
    }
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _open(Widget Function(BuildContext context) builder) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));
    if (mounted) await _loadUnread();
  }

  Future<void> _openSettings() async {
    final saved = await Navigator.of(context)
        .push(MaterialPageRoute<bool>(builder: (_) => const SettingsScreen()));
    if (mounted && saved == true) setState(_createClient);
  }

  @override
  Widget build(BuildContext context) {
    final client = _client;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Featurama Example'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: client == null
          ? Center(
              child: FilledButton(
                onPressed: _openSettings,
                child: const Text('Enter your project key'),
              ),
            )
          : ListView(
              children: [
                ListTile(
                  leading: const Icon(Icons.lightbulb_outline),
                  title: const Text('Feature requests'),
                  onTap: () => _open(
                    (context) => FeaturamaScreen(
                      client: client,
                      accentColor: _accent,
                      brightness: Theme.of(context).brightness,
                      onClose: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.chat_bubble_outline),
                  title: const Text('Support chat'),
                  trailing: _unread == 0
                      ? null
                      : Badge(label: Text('$_unread')),
                  onTap: () => _open(
                    (context) => FeaturamaSupportScreen(
                      client: client,
                      accentColor: _accent,
                      brightness: Theme.of(context).brightness,
                      deviceInfo: const {'appVersion': '1.0.0'},
                      onClose: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.workspace_premium_outlined),
                  title: const Text('Paying user'),
                  value: _isPaying,
                  onChanged: (value) {
                    setState(() => _isPaying = value);
                    unawaited(_identify());
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Simulate a tapped notification'),
                  onTap: () => openFeaturamaNotification(
                    const {
                      'featurama':
                          '{"type":"support_reply","conversationId":""}',
                    },
                    navigator: Navigator.of(context),
                    client: client,
                    accentColor: _accent,
                    brightness: Theme.of(context).brightness,
                  ),
                ),
              ],
            ),
    );
  }
}
