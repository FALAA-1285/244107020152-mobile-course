import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/api_key_store.dart';

/// API key disimpan di Android Keystore / iOS Keychain lewat
/// flutter_secure_storage, tidak pernah ditulis di source code.
class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'ai_api_key';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> save(String key) => _storage.write(key: _key, value: key.trim());

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// Implementasi di memori untuk test dan screenshot.
class InMemoryApiKeyStore implements ApiKeyStore {
  InMemoryApiKeyStore([this._value]);

  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> save(String key) async => _value = key.trim();

  @override
  Future<void> clear() async => _value = null;
}
