/// Konfigurasi build lewat `--dart-define`.
///
/// URL API adalah konfigurasi PUBLIK (bisa diekstrak dari APK), bukan secret.
/// Jangan pernah menaruh API key/password di sini.
///
///   flutter run --dart-define=API_BASE_URL=https://staging.api.kampus.test
///   flutter build appbundle --release --dart-define=API_BASE_URL=https://api.kampus.test
class AppConfig {
  const AppConfig._();

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://staging.api.kampus.test',
  );

  /// Menolak URL non-HTTPS agar token tidak pernah terkirim lewat cleartext.
  static Uri requireHttps(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw ArgumentError.value(url, 'API_BASE_URL', 'harus URL https');
    }
    return uri;
  }
}
