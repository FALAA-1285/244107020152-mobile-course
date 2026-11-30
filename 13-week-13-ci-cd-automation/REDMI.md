# CI/CD & Automation
Tujuan pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. menjelaskan alur CI/CD dari commit sampai artefak aplikasi;
2. membuat workflow untuk format, analisis, test, dan build Android;
3. menyimpan APK/AAB sebagai artefak yang bisa ditinjau;
4. memakai versioning dan memahami batasan penyimpanan secret.

---
### Konsep

#### CI dan CD
**CI (Continuous Integration)** menjalankan pemeriksaan otomatis setiap kali perubahan diajukan atau di-push. **CD (Continuous Delivery)** mengotomatiskan penyiapan/pengiriman rilis.

```text
commit / PR ──► runner ambil source + setup Flutter ──► format ─► analyze ─► test
                                                                              │ lulus
                                               artefak APK/AAB ◄── build ◄────┘
```

#### Event dan permission
| Event | Kegunaan |
|---|---|
| `pull_request` | Memeriksa perubahan sebelum merge |
| `push` ke `main` | Memeriksa branch utama setelah merge |
| `workflow_dispatch` | Menjalankan manual dari tab Actions |

Prinsip *least privilege*: job yang hanya membaca kode cukup `permissions: contents: read`. PR dari fork tidak mendapat akses ke GitHub Secrets.

---
### Praktikum
Project: `Source Code/ci_cd_lab` (aplikasi daftar tugas minggu 12 + info build). Versi `1.1.0+2`.

#### Praktikum 1 – File workflow CI
File berada di **root repository** `.github/workflows/flutter-ci.yml` (GitHub hanya membaca workflow di sana), dengan `working-directory` ke folder project:

```yaml
name: Flutter CI

on:
  push:
    branches: [main]
    paths:
      - "13-week-13-ci-cd-automation/Source Code/ci_cd_lab/**"
      - ".github/workflows/flutter-ci.yml"
  pull_request:
    branches: [main]
    paths: [ ...sama... ]
  workflow_dispatch:

permissions:
  contents: read

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  test-and-build:
    runs-on: ubuntu-latest
    timeout-minutes: 30
    defaults:
      run:
        working-directory: "13-week-13-ci-cd-automation/Source Code/ci_cd_lab"
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4          # Java 17 untuk Gradle Android
        with: { distribution: temurin, java-version: "17" }
      - uses: subosito/flutter-action@v2
        with: { channel: stable, flutter-version: 3.47.7, cache: true }
      - run: flutter pub get
      - run: dart format --output=none --set-exit-if-changed .
      - run: flutter analyze --fatal-infos
      - run: flutter test --coverage
      - run: flutter build apk --release --dart-define=BUILD_SHA=${{ github.sha }} --dart-define=APP_ENV=ci
      - run: flutter build appbundle --release --dart-define=BUILD_SHA=${{ github.sha }} --dart-define=APP_ENV=ci
      - uses: actions/upload-artifact@v4
        with:
          name: android-builds
          path: |
            13-week-13-ci-cd-automation/Source Code/ci_cd_lab/build/app/outputs/flutter-apk/app-release.apk
            13-week-13-ci-cd-automation/Source Code/ci_cd_lab/build/app/outputs/bundle/release/app-release.aab
          if-no-files-found: error
          retention-days: 7
```
Penyesuaian dari contoh codelab: `paths` agar workflow tidak berjalan untuk perubahan minggu lain, `setup-java` dan `flutter-version` di-pin agar hasil sama dengan lokal, serta `BUILD_SHA` agar artefak dapat ditelusuri ke commit.

#### Praktikum 2 – Pemeriksaan lokal
Sebelum push, semua langkah workflow dijalankan berurutan di lokal (script `set -e`, berhenti di langkah pertama yang gagal):

![alt text](screenshots/01-pipeline-lokal-lulus.png)

Tidak ada pemeriksaan yang dihapus agar "hijau"; `dart format` tidak mengubah file (0 changed).

#### Praktikum 3 – Build dan artefak
| Artefak | Ukuran | Kegunaan |
|---|---|---|
| `app-release.apk` | 46,2 MB | Instalasi & uji internal |
| `app-release.aab` | 45,7 MB | Distribusi Google Play |

Build sukses ≠ siap publikasi: release masih ditandatangani **debug key** bawaan template, belum diuji di perangkat, dan belum diunggah ke Play Store.

#### Praktikum 4 – Versioning
`version: 1.1.0+2` → versionName `1.1.0`, versionCode `2` (dicek dengan `aapt dump badging`: `versionCode='2' versionName='1.1.0'`). Test `BuildInfo.appVersion sama dengan version di pubspec.yaml` mencegah versi di aplikasi lupa diperbarui. Tag `v1.1.0` dibuat setelah workflow di GitHub hijau pada commit `ccdf72c`.

#### Praktikum 5 – Secret dan konfigurasi
- Tidak ada token/password/keystore di repository maupun workflow.
- `BUILD_SHA` dan `APP_ENV` adalah konfigurasi **publik**. Terbukti dapat diekstrak: string SHA commit ditemukan di `lib/arm64-v8a/libapp.so` di dalam APK. Karena itu `--dart-define` tidak boleh dipakai untuk secret.
- Material signing produksi nantinya disimpan di GitHub Secrets dan hanya diinjeksikan di workflow rilis yang dibatasi, bukan di workflow PR.

#### Praktikum 6 – Menjalankan workflow
| Langkah | Status |
|---|---|
| Commit file workflow | ✔ commit `ccdf72c` |
| Push ke GitHub & buka tab Actions | Belum – sesuai arahan, perubahan hanya di-commit (belum di-push) |
| Kegagalan test membuat job gagal | ✔ dibuktikan lokal (exit code 1) |
| Unduh artefak & catat commit | Lokal: SHA-256 & commit dicatat di [`docs/pipeline-report.md`](docs/pipeline-report.md) |

Bukti test gagal menghentikan pipeline:

![alt text](screenshots/02-test-gagal-menghentikan-pipeline.png)

Info build di aplikasi (dibangun dengan `--dart-define` yang sama dengan artefak):

![alt text](screenshots/03-info-build-di-aplikasi.png)

> Gambar 01–02 adalah render dari output terminal asli; gambar 03 dirender dari widget aplikasi melalui `screenshot_test/`.

#### Hasil Testing
```text
PS ...\13-week-13-ci-cd-automation\Source Code\ci_cd_lab> flutter analyze --fatal-infos
Analyzing ci_cd_lab...
No issues found! (ran in 2.1s)

PS ...\13-week-13-ci-cd-automation\Source Code\ci_cd_lab> flutter test --coverage
00:02 +21: All tests passed!

PS ...\13-week-13-ci-cd-automation\Source Code\ci_cd_lab> flutter build apk --release --dart-define=BUILD_SHA=ccdf72c4126d46a49a8a69e8a4126acc1c64fe2c --dart-define=APP_ENV=ci
Running Gradle task 'assembleRelease'...                          735.4s
√ Built build\app\outputs\flutter-apk\app-release.apk (46.2MB)

PS ...\13-week-13-ci-cd-automation\Source Code\ci_cd_lab> flutter build appbundle --release --dart-define=BUILD_SHA=ccdf72c4126d46a49a8a69e8a4126acc1c64fe2c --dart-define=APP_ENV=ci
Running Gradle task 'bundleRelease'...                             11.7s
√ Built build\app\outputs\bundle\release\app-release.aab (45.7MB)
```

---
### Tugas
1. Workflow CI dengan format, analisis, dan test. ✔ `.github/workflows/flutter-ci.yml`
2. Build APK dan AAB, simpan sebagai artefak. ✔ (`upload-artifact`, lokal: lihat SHA-256)
3. Jalankan workflow lewat PR/push + bukti hasil dan commit. ◐ Dijalankan lokal dengan langkah identik pada commit `ccdf72c`; run GitHub Actions akan terjadi setelah `git push` (belum dilakukan sesuai instruksi).
4. Dokumentasi versi berikutnya, pemeriksaan, dan risiko keamanan. ✔ [`docs/pipeline-report.md`](docs/pipeline-report.md)

#### Cara Menjalankan
```bash
# lokal (langkah sama dengan CI)
cd "13-week-13-ci-cd-automation/Source Code/ci_cd_lab"
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release --dart-define=BUILD_SHA=$(git rev-parse HEAD) --dart-define=APP_ENV=ci
flutter build appbundle --release --dart-define=BUILD_SHA=$(git rev-parse HEAD) --dart-define=APP_ENV=ci

# GitHub: git push origin main  → tab Actions → "Flutter CI" → unduh artefak android-builds
```

---
### Refleksi
**1. Masalah apa yang terdeteksi otomatis sebelum perubahan di-merge?**
Kode yang belum diformat, peringatan analyzer (termasuk level *info* karena `--fatal-infos`), test yang gagal (contoh: bug `setState` minggu 12 akan langsung membuat job merah), dan kegagalan build release Android, misalnya konfigurasi Gradle atau resource yang rusak. Versi di aplikasi yang tidak sama dengan `pubspec.yaml` juga tertangkap oleh test.

**2. Informasi apa yang dibutuhkan untuk menyelidiki build yang gagal?**
Commit SHA dan branch pemicu, step yang gagal beserta log lengkapnya, versi Flutter/Java runner (di-pin agar bisa direproduksi lokal), dan perbedaan dengan run terakhir yang hijau. Karena langkah lokal identik dengan workflow, kegagalan bisa direproduksi dengan perintah yang sama.

**3. Bagian mana yang masih butuh persetujuan atau pemeriksaan manual sebelum rilis?**
Signing dengan upload key produksi (saat ini masih debug key), uji di perangkat nyata, review izin dan konfigurasi aplikasi, catatan rilis, serta keputusan untuk membuat tag dan mengunggah ke Play Console. CI hanya membuktikan bahwa kode lolos pemeriksaan otomatis, bukan bahwa aplikasi siap dipakai pengguna.
