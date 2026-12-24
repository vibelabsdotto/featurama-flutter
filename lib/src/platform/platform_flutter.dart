import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';

Future<String?> readValue(String key) async =>
    (await SharedPreferences.getInstance()).getString(key);

Future<void> writeValue(String key, String value) async {
  final saved = await (await SharedPreferences.getInstance()).setString(
    key,
    value,
  );
  if (!saved) throw StateError('Could not persist $key');
}

String? get deviceLocale => PlatformDispatcher.instance.locale.toLanguageTag();
