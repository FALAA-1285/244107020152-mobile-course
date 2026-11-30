# Laporan Pipeline CI/CD – Minggu 13

## 1. Ringkasan

| Item | Nilai |
|---|---|
| Workflow | [`.github/workflows/flutter-ci.yml`](../../.github/workflows/flutter-ci.yml) (di root repo, karena GitHub hanya membaca folder itu) |
| Project | `13-week-13-ci-cd-automation/Source Code/ci_cd_lab` |
| Commit yang diuji & di-build | `ccdf72c4126d46a49a8a69e8a4126acc1c64fe2c` (`ci(week-13): workflow GitHub Actions ...`) |
| Versi | `1.1.0+2` (versionName 1.1.0, versionCode 2 – diverifikasi dengan `aapt dump badging`) |
| Status di GitHub Actions | **Belum dijalankan**: sesuai instruksi, perubahan hanya di-commit tanpa push. Workflow akan berjalan otomatis saat branch `main` di-push |
| Status lokal | Semua langkah workflow dijalankan berurutan di mesin lokal dengan `set -e` → **exit 0** |

## 2. Pemeriksaan yang dijalankan

| # | Langkah | Perintah | Hasil lokal |
|---|---|---|---|
| 1 | Dependensi | `flutter pub get` | Got dependencies |
| 2 | Format | `dart format --output=none --set-exit-if-changed .` | 13 file, 0 berubah |
| 3 | Analisis | `flutter analyze --fatal-infos` | No issues found |
| 4 | Test | `flutter test --coverage` | 21 test lulus |
| 5 | Build APK | `flutter build apk --release --dart-define=BUILD_SHA=<sha> --dart-define=APP_ENV=ci` | 46,2 MB (Gradle 735 s, build pertama) |
| 6 | Build AAB | `flutter build appbundle --release ...` | 45,7 MB (11,7 s) |
| 7 | Artefak | `actions/upload-artifact@v4` (`android-builds`, 7 hari, `if-no-files-found: error`) | – (hanya di GitHub) |

Bukti kegagalan test menghentikan pipeline: test yang sengaja salah (`expect(1 + 1, 3)`) membuat `flutter test` keluar dengan **exit code 1**, sehingga step "Run tests" gagal dan step build tidak dijalankan.

## 3. Artefak lokal

| File | Ukuran | SHA-256 |
|---|---|---|
| `app-release.apk` | 48.462.472 byte | `fe0c128491210c9cfa0fcd63e6a810f93b4c9691557d7f69ef666f660308cae4` |
| `app-release.aab` | 47.878.778 byte | `2696de67564d2d711bee27e2f7129f41d6522fc1003d67dc9e664d5a171584f7` |

Keterlacakan: string `ccdf72c4126d46a49a8a69e8a4126acc1c64fe2c` ditemukan di `lib/arm64-v8a/libapp.so` di dalam APK, dan dialog **Info build** di aplikasi menampilkan `Commit: ccdf72c`.

Artefak tidak di-commit ke repository (folder `build/` di-ignore).

## 4. Versi berikutnya

| Versi | Isi | Alasan |
|---|---|---|
| `1.1.0+2` (sekarang) | Pipeline CI + info build | MINOR: fitur baru yang kompatibel |
| `1.2.0+3` (berikutnya, minggu 14) | Kandidat beta + Crashlytics/Analytics | MINOR: fitur monitoring baru; build number naik untuk setiap unggahan |
| `v1.1.0` (tag) | Dibuat setelah workflow di GitHub hijau pada commit di atas | Tag hanya boleh menunjuk commit yang sudah lolos pemeriksaan |

## 5. Risiko keamanan yang masih perlu ditangani

| Risiko | Kondisi sekarang | Tindak lanjut |
|---|---|---|
| Release ditandatangani **debug key** | `signingConfig = signingConfigs.getByName("debug")` bawaan template | Buat upload keystore, simpan base64 + password di GitHub Secrets, decode hanya di workflow rilis yang dibatasi (bukan workflow PR) |
| Nilai `--dart-define` bisa diekstrak | Terbukti: SHA commit terbaca dari `libapp.so` | Hanya untuk konfigurasi publik (commit, env, URL). Tidak boleh untuk token/password |
| Action pihak ketiga | `subosito/flutter-action@v2` (tag mayor) | Pertimbangkan pin ke commit SHA action |
| Artefak berisi APK yang bisa diunduh siapa pun yang punya akses repo | Retensi 7 hari | Jangan bagikan publik; repo privat bila perlu |
| PR dari fork | Tidak mendapat Secrets (perilaku GitHub) | Pertahankan; jangan pakai `pull_request_target` untuk build |
