import 'package:cupertino_ui/cupertino_ui.dart';

import '../featurama_client.dart';
import 'strings/featurama_strings.dart';
import 'support/support_chat.dart';
import 'theme/create_theme.dart';

/// A full-screen support chat between the person using the app and you.
///
/// Every installation has one continuous conversation. The screen loads new
/// messages every five seconds while it is visible. Enable the support chat in
/// the Featurama dashboard; otherwise the screen says that it is unavailable.
///
/// ```dart
/// Navigator.of(context).push(
///   CupertinoPageRoute<void>(
///     builder: (context) => FeaturamaSupportScreen(
///       client: client,
///       brightness: MediaQuery.platformBrightnessOf(context),
///       onClose: () => Navigator.of(context).pop(),
///     ),
///   ),
/// );
/// ```
class FeaturamaSupportScreen extends StatelessWidget {
  /// Creates a new [FeaturamaSupportScreen].
  const FeaturamaSupportScreen({
    required this.client,
    super.key,
    this.accentColor = const Color(0xFF007AFF),
    this.brightness = Brightness.light,
    this.onClose,
    this.strings,
    this.submitterIdentifier,
    this.deviceInfo,
  });

  /// The Featurama API client to use for data fetching.
  final FeaturamaClient client;

  /// Accent color for the UI theme. Defaults to iOS blue (#007AFF).
  final Color accentColor;

  /// Brightness of the UI (light or dark). Defaults to light.
  final Brightness brightness;

  /// Called when the user taps close. If null, no close button is shown.
  final VoidCallback? onClose;

  /// Texts to use. Defaults to the bundled strings of the device language.
  final FeaturamaStrings? strings;

  /// Author of the messages. Defaults to [FeaturamaClient.currentIdentifier].
  final String? submitterIdentifier;

  /// Additional details for the developer, for example `appVersion`.
  ///
  /// Platform, OS version, language and screen size are included automatically.
  final Map<String, dynamic>? deviceInfo;

  @override
  Widget build(BuildContext context) => SupportChat(
    client: client,
    theme: createTheme(accentColor, brightness),
    strings:
        strings ??
        FeaturamaStrings.forLocale(View.of(context).platformDispatcher.locale),
    identifier: submitterIdentifier,
    deviceInfo: deviceInfo,
    onBack: onClose,
  );
}
