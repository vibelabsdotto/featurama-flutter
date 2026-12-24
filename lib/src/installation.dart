import 'dart:convert';
import 'dart:math';

import 'platform/platform.dart'
    if (dart.library.ui) 'platform/platform_flutter.dart';

final _random = Random.secure();
final _pending = <String, Future<String>>{};

List<int> _randomBytes(int length) =>
    List<int>.generate(length, (_) => _random.nextInt(256));

/// Random version 4 UUID.
String generateUuid() {
  final bytes = _randomBytes(16);
  bytes[6] = (bytes[6] & 0x0F) | 0x40;
  bytes[8] = (bytes[8] & 0x3F) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// Stable anonymous identifier of this installation.
Future<String> getOrCreateDeviceIdentifier() =>
    _getOrCreate('featurama_voter_id', generateUuid);

/// Secret of this installation and the only key to its support conversation.
Future<String> getOrCreateUserToken() => _getOrCreate(
  'featurama_user_token',
  () => base64Url.encode(_randomBytes(32)).replaceAll('=', ''),
);

// Concurrent first uses must not create two identities for one installation.
Future<String> _getOrCreate(String key, String Function() create) {
  return _pending[key] ??= _readOrCreate(key, create).whenComplete(() {
    _pending.remove(key);
  });
}

Future<String> _readOrCreate(String key, String Function() create) async {
  final existing = await readValue(key);
  if (existing != null && existing.isNotEmpty) return existing;
  final value = create();
  await writeValue(key, value);
  return value;
}
