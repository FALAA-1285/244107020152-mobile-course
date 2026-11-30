# Release Report – Kandidat Beta 1.2.0+3

## 1. Identitas kandidat

| Item | Nilai |
|---|---|
| Aplikasi | `release_monitor` (`com.ahmadfalahi.release_monitor`), lanjutan `ci_cd_lab` minggu 13 |
| Versi / build | `1.2.0+3` (minggu 13: `1.1.0+2`) |
| Commit | `91a82b10de3b8c3cbda27be6055fc6f14b94c8f5` – `feat(week-14): kandidat beta 1.2.0+3 dengan Crashlytics dan Analytics` |
| Artefak | `build/app/outputs/bundle/release/app-release.aab` – 50.342.353 byte (48,0 MB) |
| SHA-256 AAB | `af81f53cfae7ed9802070d99d6af160758ee91a12621e6b11ed6564df3eb5967` |
| Flag build | `--dart-define=APP_ENV=beta --dart-define=BUILD_SHA=<commit>` |
| Signing | **Debug key** (bawaan template) – belum layak diunggah ke Play Console |

AAB tidak di-commit dan tidak dibagikan publik.

## 2. Catatan rilis (draft)

- Baru: tombol **Kirim feedback beta** (event Analytics `beta_feedback_sent`).
- Baru: pelaporan crash otomatis (Crashlytics) untuk error Flutter dan error async yang tidak tertangani; kegagalan memuat/menyimpan tugas dicatat sebagai error non-fatal.
- Baru: dialog **Info build** menampilkan versi, lingkungan, commit, dan backend monitoring.
- Perbaikan: penyaring Analytics tidak lagi membuang parameter `screen_name`.
- Batasan: data tugas masih in-memory (hilang saat aplikasi ditutup); tombol uji error hanya ada di build non-produksi.

## 3. Hasil pemeriksaan pada commit kandidat

| Perintah | Hasil |
|---|---|
| `flutter pub get` | Got dependencies |
| `dart format --output=none --set-exit-if-changed .` | 19 file, 0 berubah |
| `flutter analyze --fatal-infos` | No issues found |
| `flutter test` | 31 test lulus |
| `flutter build appbundle --release ...` | AAB 48,0 MB (Gradle 90,6 s) |

## 4. Distribusi

| Langkah | Status | Keterangan |
|---|---|---|
| Play Console → Internal testing | **Belum dilakukan** | Tidak ada akses akun Google Play Console di lingkungan pengerjaan |
| Firebase App Distribution | **Belum dilakukan** | Project Firebase untuk aplikasi ini belum dibuat (`flutterfire configure` butuh login akun Google pemilik) |
| Uji di perangkat Android | **Belum dilakukan** | Tidak ada perangkat/emulator Android aktif saat pengerjaan |

Sesuai instruksi codelab, **tidak ada bukti distribusi atau dashboard yang dibuat-buat**. Langkah yang harus dilakukan mahasiswa dengan akunnya sendiri:

1. `flutterfire configure` → pilih/buat project, platform Android (membuat `firebase_options.dart`, `google-services.json`, plugin Gradle).
2. Buat upload keystore, ganti `signingConfig` release, build ulang AAB dengan build number baru (`1.2.0+4`).
3. Play Console → aplikasi → **Internal testing** → tambah tester (email) → buat rilis → unggah AAB → isi catatan rilis di atas → mulai distribusi → bagikan tautan opt-in hanya ke tester.
   Alternatif: Firebase App Distribution → unggah APK/AAB → undang tester.
4. Catat setiap laporan tester dengan format di bagian 6.

## 5. Monitoring dan telemetry

| Sinyal | Implementasi | Verifikasi lokal | Verifikasi dashboard |
|---|---|---|---|
| Crash fatal Flutter | `FlutterError.onError = recordFlutterFatalError` | Test `FlutterError dan error async dikirim sebagai crash fatal` | Belum (Firebase belum dikonfigurasi) |
| Crash fatal async | `PlatformDispatcher.instance.onError` → `recordError(fatal: true)`, return `true` | Test yang sama | Belum |
| Error non-fatal uji | Tombol 🐞 (non-produksi) → `recordError(StateError(...))` | Test `tombol uji mengirim error non-fatal`, screenshot 02 | Belum |
| Event non-sensitif | `beta_feedback_sent {screen_name: home}` | Test `feedback beta mencatat event non-sensitif`, screenshot 01 | Belum |
| Fallback tanpa Firebase | `initMonitoring()` → `LocalMonitoringService` | Test `tanpa konfigurasi Firebase aplikasi memakai monitoring lokal` (log: `PlatformException(channel-error ...)`) | – |

Arti event:
| Event | Parameter | Arti |
|---|---|---|
| `beta_feedback_sent` | `screen_name` (string, nama layar) | Tester menekan tombol feedback di layar tersebut |

Koleksi Crashlytics dimatikan di debug (`setCrashlyticsCollectionEnabled(!kDebugMode)`) agar dashboard hanya berisi data build uji/beta.

## 6. Format laporan tester

| Field | Isi |
|---|---|
| Versi/build | contoh `1.2.0+3 (91a82b1)` – lihat dialog Info build |
| Perangkat & OS | contoh Redmi Note 12, Android 14 |
| Langkah reproduksi | 1. … 2. … |
| Hasil yang diharapkan | … |
| Hasil aktual | … |
| Bukti | Screenshot yang sudah disamarkan (tanpa email/token/data pribadi) |

## 7. Temuan, dampak, keputusan

| # | Temuan | Sumber | Dampak | Keputusan |
|---|---|---|---|---|
| R-01 | `AnalyticsGuard` membuang `screen_name` (regex substring `name`) | Test unit saat menyiapkan kandidat | Event feedback tanpa konteks layar → data beta tidak bisa dianalisis per layar | Diperbaiki sebelum build kandidat + test regresi |
| R-02 | Release masih memakai debug key | Review konfigurasi | Tidak bisa diunggah ke Play Console | **Tahan distribusi** sampai upload key tersedia |
| R-03 | Data tugas in-memory | Review fitur | Data hilang saat aplikasi ditutup | Diterima untuk beta internal, dicatat di catatan rilis |

**Keputusan**: kandidat `1.2.0+3` **lolos pemeriksaan otomatis**, tetapi **distribusi ditahan** sampai (1) Firebase dikonfigurasi dan event/crash uji terlihat di dashboard dengan versi yang benar, (2) AAB ditandatangani upload key, (3) alur utama diuji di minimal satu perangkat Android.

## 8. Langkah berikutnya

1. `flutterfire configure`, build `1.2.0+4`, kirim 1 error non-fatal uji + 1 event, cek di dashboard (versi, perangkat, stack trace, tanpa data pribadi).
2. Unggah ke Internal testing / App Distribution, undang 3–5 tester.
3. Pantau crash-free users/sessions dan issue baru selama 3 hari; reproduksi setiap crash sebelum menyimpulkan.
4. Perluas distribusi hanya jika tidak ada crash pada alur utama.

## 9. Penggunaan AI

Lihat [`ai-log-analysis.md`](ai-log-analysis.md): log yang disamarkan, prompt, hipotesis AI, verifikasi dengan kode & test, serta saran AI yang ditolak.
