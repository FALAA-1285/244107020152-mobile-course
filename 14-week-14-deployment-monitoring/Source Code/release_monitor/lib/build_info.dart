/// Informasi build yang diisi saat kompilasi lewat `--dart-define`.
///
/// Ini konfigurasi PUBLIK (bisa diekstrak dari aplikasi), bukan secret.
/// CI mengisi BUILD_SHA dengan commit agar artefak dapat ditelusuri.
class BuildInfo {
  const BuildInfo._();

  static const appVersion = '1.2.0+3';
  static const sha = String.fromEnvironment('BUILD_SHA', defaultValue: 'local');
  static const env = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static String get shortSha => sha.length > 7 ? sha.substring(0, 7) : sha;
}
