import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'os_version.dart' if (dart.library.io) 'os_version_io.dart';

/// Basic device details for a support message. Values in [extra] win.
Map<String, dynamic> collectDeviceInfo(
  BuildContext context,
  Map<String, dynamic>? extra,
) {
  final display = View.of(context).display;
  final mobile =
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;
  return {
    'platform': kIsWeb
        ? 'Web'
        : switch (defaultTargetPlatform) {
            TargetPlatform.android => 'Android',
            TargetPlatform.iOS => 'iOS',
            TargetPlatform.macOS => 'macOS',
            TargetPlatform.windows => 'Windows',
            TargetPlatform.linux => 'Linux',
            TargetPlatform.fuchsia => 'Fuchsia',
          },
    'osVersion': ?osVersion,
    if (mobile && !kIsWeb)
      'deviceType': display.size.shortestSide / display.devicePixelRatio >= 600
          ? 'Tablet'
          : 'Phone',
    'locale': View.of(context).platformDispatcher.locale.toLanguageTag(),
    'screenWidth': display.size.width.round(),
    'screenHeight': display.size.height.round(),
    'screenScale': display.devicePixelRatio,
    ...?extra,
  };
}
