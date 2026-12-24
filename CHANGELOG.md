# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## 0.1.0

First release on pub.dev.

- `FeaturamaScreen`: feature requests with filters, votes, comments, editing,
  images and pending badges.
- `FeaturamaSupportScreen`: support chat with images, full-screen preview,
  unread badge and retry without duplicates. The feedback screen links to it
  when support is enabled in the dashboard.
- `FeaturamaClient.identify`: shows the developer who writes and whether the
  user pays. Failed calls are repeated automatically.
- Push notifications through any push library: `onRequestPushToken`,
  `registerPushToken`, `removePushToken` and `openFeaturamaNotification`.
- Review card and `onRequestShipped` after a wish of the user went live.
- Texts in 11 languages that follow the device language, with
  `FeaturamaStrings.forLocale` and `copyWith` for changes.
- `package:featurama/client.dart` for custom UIs and plain Dart programs.
- Works with older Featurama backends. Unsupported features stay hidden.
- Requires Flutter 3.47, because the UI builds on `cupertino_ui`.
