import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kontrak penyimpanan token. Test memakai fake, aplikasi memakai
/// [SecureTokenStore] (Android Keystore / iOS Keychain).
abstract interface class TokenStore {
  Future<void> save({required String access, required String refresh});
  Future<String?> readAccess();
  Future<String?> readRefresh();
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            // v11: data dienkripsi dengan kunci di Android Keystore.
            // Opsi lama `encryptedSharedPreferences` sudah tidak ada.
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;
  static const accessKey = 'access_token';
  static const refreshKey = 'refresh_token';

  @override
  Future<void> save({required String access, required String refresh}) async {
    await _storage.write(key: accessKey, value: access);
    await _storage.write(key: refreshKey, value: refresh);
  }

  @override
  Future<String?> readAccess() => _storage.read(key: accessKey);

  @override
  Future<String?> readRefresh() => _storage.read(key: refreshKey);

  /// Hanya menghapus kunci milik sesi, bukan seluruh storage.
  @override
  Future<void> clear() async {
    await _storage.delete(key: accessKey);
    await _storage.delete(key: refreshKey);
  }
}
