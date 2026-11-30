/// Kontrak penyimpanan API key. Key tidak pernah ditulis di source code;
/// pengguna memasukkannya lewat dialog pengaturan.
abstract interface class ApiKeyStore {
  Future<String?> read();
  Future<void> save(String key);
  Future<void> clear();
}
