/// Fallback for plain Dart programs, where neither Flutter nor its plugins are
/// available. Values live as long as the process.
library;

final _values = <String, String>{};

Future<String?> readValue(String key) async => _values[key];

Future<void> writeValue(String key, String value) async => _values[key] = value;

String? get deviceLocale => null;
