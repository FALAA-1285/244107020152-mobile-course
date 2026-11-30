/// Penjaga agar event Analytics tetap NON-SENSITIF dan valid.
///
/// - Nama event/parameter: huruf awal, huruf/angka/underscore, maks. 40
///   karakter (aturan Firebase Analytics).
/// - Parameter dengan kunci sensitif (email, token, password, nim, ...) atau
///   nilai yang tampak seperti email/nomor panjang dibuang, bukan dikirim.
class AnalyticsGuard {
  const AnalyticsGuard._();

  static final _name = RegExp(r'^[a-zA-Z][a-zA-Z0-9_]{0,39}$');
  // Dicocokkan per token (dipisah '_'), bukan substring: regex substring
  // lama ikut membuang `screen_name` karena mengandung "name".
  static const _sensitiveTokens = {
    'email',
    'token',
    'password',
    'pass',
    'nim',
    'nik',
    'phone',
    'telp',
    'hp',
    'nama',
    'address',
    'alamat',
    'username',
  };
  static const _sensitiveKeys = {
    'name',
    'full_name',
    'user_name',
    'user_id',
    'userid',
  };

  static bool isSensitiveKey(String key) {
    final k = key.toLowerCase();
    return _sensitiveKeys.contains(k) ||
        k.split('_').any(_sensitiveTokens.contains);
  }

  static final _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+');
  static final _longNumber = RegExp(r'\d{8,}');

  static ({String name, Map<String, Object> parameters}) sanitize(
    String name,
    Map<String, Object> parameters,
  ) {
    if (!_name.hasMatch(name)) {
      throw ArgumentError.value(name, 'name', 'nama event tidak valid');
    }
    final safe = <String, Object>{};
    parameters.forEach((key, value) {
      if (!_name.hasMatch(key) || isSensitiveKey(key)) return;
      if (value is String &&
          (_email.hasMatch(value) || _longNumber.hasMatch(value))) {
        return;
      }
      safe[key] = value is String && value.length > 100
          ? value.substring(0, 100)
          : value;
    });
    return (name: name, parameters: safe);
  }
}
