# Featurama for Flutter

Feature requests with votes, a support chat with images and a review prompt for
your Flutter app. Connects to [Featurama](https://featurama.app).

- **Feedback screen**: requests, votes, comments, images, status filters
- **Support chat**: one conversation per user, unread badge, retry without
  duplicates
- **Paying users**: see in the dashboard who pays and on which plan
- **Push**: replies and status changes, with any push library
- **Review card**: asks for a store review after a user's wish went live
- 11 languages, light and dark mode, large text and screen readers

## Get started

Requires Flutter 3.47 or later.

```sh
flutter pub add featurama
```

Create a project at [featurama.app](https://featurama.app) and copy its SDK key.
Keep one client for the lifetime of your app:

```dart
import 'package:featurama/featurama.dart';

final featurama = FeaturamaClient(apiKey: 'fm_live_your_key');
```

Open the feedback screen:

```dart
Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (context) => FeaturamaScreen(
      client: featurama,
      accentColor: Theme.of(context).colorScheme.primary,
      brightness: Theme.of(context).brightness,
      onClose: () => Navigator.of(context).pop(),
    ),
  ),
);
```

That is all you need. When the support chat is enabled in the dashboard, the
feedback screen shows the entry **Ask a question or report a problem**.

### Platform setup

- **iOS**: users can attach images. Apple requires a reason in
  `ios/Runner/Info.plist`, although no permission prompt appears:

  ```xml
  <key>NSPhotoLibraryUsageDescription</key>
  <string>Attach screenshots to your message.</string>
  ```

- **Android**: release builds need internet access in
  `android/app/src/main/AndroidManifest.xml`:

  ```xml
  <uses-permission android:name="android.permission.INTERNET"/>
  ```

## Identify your users

```dart
await featurama.identify(
  identifier: user.id, // Optional. Defaults to an anonymous device ID.
  isPaying: true,
  plan: 'pro_yearly',
  customerId: 'rc_123', // RevenueCat, Superwall, Adapty or Stripe
  name: user.name,
  email: user.email, // Receives replies when no push notification arrives.
  attributes: {'team': 'Design', 'seats': 5},
);
```

Call it at app start and whenever something changes, for example after a
purchase. Omitted fields keep their value. To remove one, list it in `clear`:

```dart
await featurama.identify(
  clear: {FeaturamaUserField.plan, FeaturamaUserField.customerId},
);
```

The call never fails because of the network. Values that could not be sent are
sent with the next SDK call. `isPaying` is a hint for you, not an entitlement
check. Create a new client when the user signs out, so the next requests no
longer use the old identifier.

## Support chat

Open the chat without the feedback screen:

```dart
Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (context) => FeaturamaSupportScreen(
      client: featurama,
      brightness: Theme.of(context).brightness,
      deviceInfo: const {'appVersion': '2.4.0'},
      onClose: () => Navigator.of(context).pop(),
    ),
  ),
);
```

Platform, OS version, language and screen size are sent with every message.
Add your app version through `deviceInfo`. Show a badge in your own UI with:

```dart
final unread = await featurama.getUnreadSupportCount();
```

Each installation has one continuous conversation. Its key is a random token in
the app's local storage, so nobody can read it with a user ID alone. It is gone
after the user deletes the app.

## Push notifications

The SDK does not depend on a push library. You pass a token, and the SDK tells
you when to ask for permission: once, right after the first message or request
was sent. Set up your Firebase service account in the project dashboard first.

A complete example with
[`firebase_messaging`](https://pub.dev/packages/firebase_messaging):

```dart
import 'package:featurama/featurama.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import 'firebase_options.dart';

final navigatorKey = GlobalKey<NavigatorState>();

final featurama = FeaturamaClient(
  apiKey: 'fm_live_your_key',
  // Runs after the first message or request. Shows the permission prompt.
  onRequestPushToken: () async {
    final settings = await FirebaseMessaging.instance.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized
        ? currentToken()
        : null;
  },
);

Future<FeaturamaPushToken?> currentToken() async {
  final token = await FirebaseMessaging.instance.getToken();
  return token == null ? null : FeaturamaPushToken.fcm(token);
}

void openNotification(RemoteMessage message) {
  final navigator = navigatorKey.currentState;
  if (navigator == null) return;
  final handled = openFeaturamaNotification(
    message.data,
    navigator: navigator,
    client: featurama,
  );
  if (!handled) {
    // Not from Featurama. Handle your own notifications here.
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MyApp(navigatorKey: navigatorKey));

  final messaging = FirebaseMessaging.instance;

  // Notifications tapped while the app was in background or closed.
  FirebaseMessaging.onMessageOpenedApp.listen(openNotification);
  final initial = await messaging.getInitialMessage();
  if (initial != null) openNotification(initial);

  // Keep the token up to date. This never shows a prompt.
  messaging.onTokenRefresh.listen(
    (token) => featurama.registerPushToken(FeaturamaPushToken.fcm(token)),
  );
  final settings = await messaging.getNotificationSettings();
  if (settings.authorizationStatus == AuthorizationStatus.authorized) {
    final token = await currentToken();
    if (token != null) await featurama.registerPushToken(token);
  }
}
```

`firebase_messaging` 17 marks `getToken` and `onTokenRefresh` as deprecated in
favor of Firebase Installation IDs. The token API keeps working and needs no
native changes. If your app already enabled registration by installation ID, call
`register()` in the callback instead, return null, and pass every ID from
`onRegistered` to `registerPushToken(FeaturamaPushToken.fcm(id))`.

Without Firebase on iOS, pass the APNs token as
`FeaturamaPushToken.apns(hexToken)`. To route to your own screens, read the
payload with `FeaturamaNotification.tryParse(data)`. Leave out
`onRequestPushToken` to ask at another moment, and call `registerPushToken`
yourself. Call `removePushToken` to stop notifications, for example on logout.

## Review prompt after a shipped request

Set your App Store and Google Play links in the dashboard. When a request this
user submitted or voted for has moved to Done since the last visit, the feedback
screen shows a dismissible card: "Your idea is live", the request title and a
**Rate the app** button. It opens the review page on iOS and the store page on
Android. Other platforms, or a missing link, get no card.

Each request shows the card once, and a device sees at most one card every
90 days. This only counts once the card was visible. The first visit only records
which requests are already done. Declined requests never trigger it.

The SDK never calls the native review prompt. To use it, pass a callback. It
follows the same rules and also fires without a store link:

```dart
FeaturamaScreen(
  client: featurama,
  onRequestShipped: (request) => InAppReview.instance.requestReview(),
)
```

## Languages and texts

The screens follow the device language: English, German, French, Spanish,
Portuguese, Italian, Dutch, Polish, Japanese, Korean and Chinese. Other
languages use English. Choose a language or change single texts with:

```dart
FeaturamaScreen(
  client: featurama,
  strings: FeaturamaStrings.forLocale(
    const Locale('de'),
  ).copyWith(title: 'Deine Ideen'),
)
```

## Build your own UI

`FeaturamaClient` offers everything the screens use:

| Area | Methods |
| --- | --- |
| Project | `getConfig` |
| User | `identify`, `currentIdentifier` |
| Requests | `getRequests`, `createRequest`, `updateRequest`, `vote`, `removeVote`, `toggleVote` |
| Comments | `getComments`, `addComment`, `voteComment`, `removeCommentVote`, `toggleCommentVote` |
| Images | `uploadImage` |
| Support | `getSupportConversation`, `sendSupportMessage`, `markSupportRead`, `getUnreadSupportCount` |
| Push | `registerPushToken`, `removePushToken` |

```dart
final me = await featurama.currentIdentifier();
final page = await featurama.getRequests(submitterIdentifier: me);

await featurama.createRequest(
  CreateRequestDto(
    title: 'Dark mode',
    description: 'Please add a dark theme.',
    submitterIdentifier: me,
    attachmentIds: [
      await featurama.uploadImage(jpegBytes, contentType: 'image/jpeg'),
    ],
  ),
);

await featurama.sendSupportMessage(
  content: 'The export button does nothing.',
  clientMessageId: messageId, // Same UUID on retry, so no duplicates.
);
```

New requests are pending until you approve them in the dashboard. Until then,
only their submitter sees them, and nobody can vote. `filter` accepts `new`,
`planned`, `in_progress` and `done`.

Plain Dart programs import `package:featurama/client.dart`. They have no
persistent storage, so every run counts as a new installation.

### Errors

Methods throw a `FeaturamaException` with a `message` and, for server errors, a
`statusCode`. Network failures have no status code.

| Exception | Status | Typical reason |
| --- | --- | --- |
| `ValidationException` | 400 | A value is missing or too long |
| `UnauthorizedException` | 401 | The key does not belong to this backend |
| `ForbiddenException` | 403 | Not the submitter, or support is switched off |
| `NotFoundException` | 404 | Unknown request, or an older backend |
| `ConflictException` | 409 | Already voted |

### Backend and key

The client uses `https://newapi.featurama.app`. Keys work only with the backend
that issued them. For a legacy project set `baseUrl: 'https://api.featurama.app'`.
HTTP is allowed for `localhost` only. The SDK key is public by design and has
access to a single project. Never put dashboard credentials into an app.

The new features need a backend that supports them. With an older one, the
support chat and the image buttons stay hidden.

## Example

[`example/`](https://github.com/vibelabsdotto/featurama-flutter/tree/main/example)
shows the feedback screen, the chat, `identify` and the push hooks:

```sh
cd example
flutter run --dart-define=FEATURAMA_API_KEY=fm_live_your_key
```

For a local backend add
`--dart-define=FEATURAMA_BASE_URL=http://localhost:3000`. On an Android device or
emulator, run `adb reverse tcp:3000 tcp:3000` first.

## License

Apache 2.0, see
[LICENSE](https://github.com/vibelabsdotto/featurama-flutter/blob/main/LICENSE).
