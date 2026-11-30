# Deployment & Monitoring
Tujuan pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. menjelaskan alur kandidat rilis hingga pengujian beta;
2. menyiapkan versi aplikasi dan Android App Bundle (AAB) untuk pengujian internal;
3. mengonfigurasi Firebase Crashlytics dan Analytics untuk pengujian;
4. meninjau sinyal rilis dan menentukan tindak lanjut berdasarkan bukti;
5. menggunakan AI secara bertanggung jawab saat menganalisis log.

---
### Konsep

#### Dari CI ke rilis beta
1. Pastikan commit kandidat lulus analisis dan test.
2. Naikkan nomor build, buat AAB release.
3. Unggah AAB ke track pengujian internal, undang tester.
4. Kumpulkan laporan, crash, dan sinyal penggunaan.
5. Reproduksi masalah, perbaiki, lalu putuskan rilis dilanjutkan atau ditahan.

#### Track pengujian
| Jalur | Cocok untuk |
|---|---|
| Google Play **Internal testing** | Pemeriksaan awal oleh kelompok kecil tester yang diundang |
| Firebase **App Distribution** | Distribusi privat bila belum punya akses Play Console |

Distribusi internal tetap sebuah rilis: tester diundang, signing key dilindungi, tidak ada data pribadi di log.

#### Versi dan commit
`version: 1.2.0+3` → versi `1.2.0`, build number `3` (naik dari `1.1.0+2` minggu 13). Kandidat dikaitkan ke commit `91a82b1` melalui `--dart-define=BUILD_SHA` dan ditampilkan di dialog Info build.

---
### Praktikum
Project: `Source Code/release_monitor` (aplikasi daftar tugas minggu 13 + monitoring).

```text
lib/
├── main.dart                         # initMonitoring() → installErrorHandlers() → runApp
├── build_info.dart                   # versi 1.2.0+3, APP_ENV, BUILD_SHA
├── monitoring/
│   ├── monitoring_service.dart       # interface + LocalMonitoringService (fallback)
│   ├── firebase_monitoring_service.dart  # Crashlytics + Analytics
│   ├── analytics_guard.dart          # validasi nama event + buang PII
│   └── bootstrap.dart                # init Firebase + handler error
└── ui/task_list_page.dart            # tombol feedback beta, uji error, info build
```

#### 1. Pemeriksaan dan build kandidat
```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
flutter build appbundle --release --dart-define=APP_ENV=beta --dart-define=BUILD_SHA=<commit>
```
![alt text](screenshots/04-pemeriksaan-dan-build-aab.png)

| Artefak | Ukuran | SHA-256 |
|---|---|---|
| `app-release.aab` | 48,0 MB | `af81f53cfae7ed9802070d99d6af160758ee91a12621e6b11ed6564df3eb5967` |

#### 2. Siapkan Firebase
```bash
flutter pub add firebase_crashlytics firebase_analytics   # firebase_core ^5.2.0, crashlytics ^6.1.0, analytics ^13.1.0
flutterfire configure                                       # dijalankan mahasiswa dengan akun Google sendiri
```
Penanganan error dipasang **setelah** Firebase siap:
```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final monitoring = await initMonitoring();   // Firebase.initializeApp() atau fallback lokal
  installErrorHandlers(monitoring);
  runApp(ReleaseMonitorApp(...));
}

void installErrorHandlers(MonitoringService monitoring) {
  FlutterError.onError = monitoring.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    monitoring.recordError(error, stack, fatal: true);
    return true;
  };
}
```
Bila `flutterfire configure` belum dijalankan, `Firebase.initializeApp()` gagal dan aplikasi tetap berjalan dengan `LocalMonitoringService` (dibuktikan test; log: `PlatformException(channel-error ...)`).

#### 3. Event non-sensitif
```dart
await _monitoring.logEvent('beta_feedback_sent', {'screen_name': 'home'});
```
`AnalyticsGuard` memastikan nama event valid (huruf awal, ≤ 40 karakter) dan membuang parameter sensitif (`email`, `*_token`, `nim`, `user_id`, …) serta nilai yang mirip email/nomor panjang.

**Bug nyata ditemukan test**: versi pertama memakai regex substring `name` sehingga `screen_name` – parameter wajib dari codelab – ikut dibuang (`Expected: {'screen_name': 'home'} Actual: {}`). Diperbaiki dengan pencocokan per token + test regresi.

#### Hasil Run
| Feedback beta tercatat | Uji error non-fatal | Info build kandidat |
|---|---|---|
| ![alt text](screenshots/01-feedback-beta-tercatat.png) | ![alt text](screenshots/02-uji-error-non-fatal.png) | ![alt text](screenshots/03-info-build-kandidat-beta.png) |

> Screenshot dirender dari widget aplikasi (`screenshot_test/`, dengan `APP_ENV=beta` dan `BUILD_SHA` commit kandidat). Gambar log adalah render output terminal asli.

#### 4. Distribusi, telemetry, dan triage
| Langkah | Status |
|---|---|
| Kandidat: versi, commit, AAB, hasil pemeriksaan | ✔ Tercatat |
| Upload ke Internal testing / App Distribution | **Belum** – tidak ada akses Play Console/Firebase project di lingkungan pengerjaan |
| Verifikasi event & crash di dashboard | **Belum** – menunggu `flutterfire configure` |
| Uji di perangkat Android | **Belum** – tidak ada perangkat aktif |

Tidak ada bukti dashboard/distribusi yang dibuat-buat. Langkah lanjutan dan format laporan tester ada di [`docs/release-report.md`](docs/release-report.md). Keputusan saat ini: **distribusi ditahan** sampai Firebase terkonfigurasi, AAB ditandatangani upload key, dan alur utama diuji di perangkat.

#### Hasil Testing
```text
PS ...\14-week-14-deployment-monitoring\Source Code\release_monitor> flutter analyze --fatal-infos
Analyzing release_monitor...
No issues found! (ran in 2.2s)

PS ...\14-week-14-deployment-monitoring\Source Code\release_monitor> flutter test
Firebase belum dikonfigurasi: PlatformException(channel-error, Unable to establish connection on channel: "dev.flutter.pigeon.firebase_core_platform_interface.FirebaseCoreHostApi.initializeCore"., null, null)
00:01 +31: All tests passed!

PS ...\release_monitor> flutter build appbundle --release --dart-define=APP_ENV=beta --dart-define=BUILD_SHA=91a82b10de3b8c3cbda27be6055fc6f14b94c8f5
Running Gradle task 'bundleRelease'...                             90.6s
√ Built build\app\outputs\bundle\release\app-release.aab (48.0MB)
```

---
### AI dan Log
Log error nyata (assertion `setState() callback argument returned a Future` dari aplikasi yang sama) disamarkan dulu (path lokal, hash objek) sebelum diberikan ke AI. AI memberi 2 hipotesis + 1 saran; kedua hipotesis diverifikasi dengan membaca kode dan test merah, sarannya (`Future.microtask`) ditolak. Detail: [`docs/ai-log-analysis.md`](docs/ai-log-analysis.md).

---
### Tugas
1. Kandidat beta dengan versi/build, commit, AAB, dan hasil pemeriksaan tercatat. ✔
2. Distribusi ke Internal testing / App Distribution + uji perangkat. ✘ Belum (tidak ada akses akun/perangkat); langkah & keterbatasan didokumentasikan.
3. Crashlytics + 1 event Analytics non-sensitif. ✔ Terimplementasi dan teruji lokal; verifikasi dashboard menunggu `flutterfire configure`.
4. `docs/release-report.md` (bukti, hasil uji, temuan, dampak, keputusan, langkah berikutnya). ✔
5. Catatan penggunaan AI, log yang disamarkan, dan verifikasi. ✔ `docs/ai-log-analysis.md`

#### Cara Menjalankan
```bash
cd "14-week-14-deployment-monitoring/Source Code/release_monitor"
flutter pub get
flutterfire configure                     # sekali, dengan akun Firebase sendiri
flutter run --dart-define=APP_ENV=beta
flutter test
flutter build appbundle --release --dart-define=APP_ENV=beta --dart-define=BUILD_SHA=$(git rev-parse HEAD)
```

---
### Refleksi
**1. Bukti apa yang diperlukan sebelum memperluas distribusi beta?**
Commit kandidat yang lolos format/analyze/test, AAB yang ditandatangani upload key dengan build number baru, bukti instalasi dan uji alur utama di perangkat tester, serta dashboard Crashlytics yang menerima error uji dengan versi yang benar dan tanpa crash baru pada alur utama selama periode pengamatan.

**2. Bagaimana memutuskan untuk menahan atau melanjutkan rilis?**
Berdasarkan bukti, bukan dugaan: jika ada crash atau bug yang memengaruhi alur utama, berisiko bagi data pengguna, atau prasyarat rilis belum terpenuhi (seperti signing dan dashboard saat ini), rilis ditahan. Data agregat hanya sinyal; setiap masalah direproduksi dan dicocokkan dengan stack trace sebelum diputuskan, lalu dicatat alasan, bukti, penanggung jawab, dan versi perbaikannya.

**3. Data apa yang tidak perlu dikirim ke layanan monitoring?**
Isi input pengguna (judul tugas), email, NIM, nama, token/kredensial, ID pengguna yang bisa ditelusuri, dan URL privat. Yang dikirim cukup nama event, nama layar, versi/build, perangkat, dan stack trace. Ini ditegakkan di kode oleh `AnalyticsGuard`, bukan hanya lewat kebiasaan.
