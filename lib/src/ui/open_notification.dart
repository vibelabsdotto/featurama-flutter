import 'package:cupertino_ui/cupertino_ui.dart';

import '../featurama_client.dart';
import '../models/push.dart';
import 'featurama_screen.dart';
import 'featurama_support_screen.dart';
import 'strings/featurama_strings.dart';
import 'support/support_chat.dart';

/// Opens the chat or the feature request a tapped push notification is about.
///
/// Pass the [data] payload of the notification and your app's [navigator].
/// Returns false when Featurama did not send the notification, so you can
/// handle it yourself. Use [FeaturamaNotification.tryParse] instead if you
/// want to route to your own screens.
///
/// ```dart
/// FirebaseMessaging.onMessageOpenedApp.listen((message) {
///   openFeaturamaNotification(
///     message.data,
///     navigator: navigatorKey.currentState!,
///     client: client,
///   );
/// });
/// ```
bool openFeaturamaNotification(
  Map<String, dynamic> data, {
  required NavigatorState navigator,
  required FeaturamaClient client,
  Color accentColor = const Color(0xFF007AFF),
  Brightness brightness = Brightness.light,
  FeaturamaStrings? strings,
  String? submitterIdentifier,
}) {
  final notification = FeaturamaNotification.tryParse(data);
  if (notification == null) return false;
  final isSupport = notification.type == FeaturamaNotificationType.supportReply;
  // An open chat shows the reply already.
  if (isSupport && SupportChat.isOnTop) return true;
  navigator.push(
    CupertinoPageRoute<void>(
      builder: (context) => isSupport
          ? FeaturamaSupportScreen(
              client: client,
              accentColor: accentColor,
              brightness: brightness,
              strings: strings,
              submitterIdentifier: submitterIdentifier,
              onClose: () => Navigator.of(context).pop(),
            )
          : FeaturamaScreen(
              client: client,
              accentColor: accentColor,
              brightness: brightness,
              strings: strings,
              submitterIdentifier: submitterIdentifier,
              initialRequestId: notification.requestId,
              onClose: () => Navigator.of(context).pop(),
            ),
    ),
  );
  return true;
}
