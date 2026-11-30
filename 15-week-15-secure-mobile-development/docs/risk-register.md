# Risk Register – campus_notify

Skala: Likelihood (L) dan Impact (I) 1–3; Skor = L x I (7–9 Tinggi, 4–6 Sedang, 1–3 Rendah).
"Sesudah" adalah risiko sisa setelah perbaikan minggu 15.

| ID | Risiko | OWASP | Awal (L×I) | Kontrol | Sisa (L×I) | Status | Pemilik |
|---|---|---|---|---|---|---|---|
| SEC-001 | Kredensial tertanam di `LoginPage` | M1 | 3×3 = **9** | Form login, tanpa kredensial bawaan, pesan error generik | 1×3 = 3 | Diperbaiki | Mahasiswa |
| SEC-002 | Loop refresh token tanpa batas pada 401 | M3 | 2×3 = **6** | Retry maks. 1x, sesi dibersihkan, `onSessionExpired` | 1×2 = 2 | Diperbaiki | Mahasiswa |
| SEC-003 | Base URL hardcoded, HTTP tidak ditolak | M8/M5 | 2×2 = 4 | `--dart-define` + `requireHttps`, `usesCleartextTraffic=false`, network security config | 1×2 = 2 | Diperbaiki | Mahasiswa |
| SEC-004 | MITM dengan CA palsu / CA pengguna | M5 | 2×3 = **6** | Hanya CA sistem (config), CA pinning di Dio (`pinned_http.dart`) | 1×3 = 3 | Diperbaiki (pinning siap, aktif saat API produksi tersedia) | Mahasiswa |
| SEC-005 | Data aplikasi ikut backup/transfer perangkat | M9 | 2×2 = 4 | `allowBackup=false`, `dataExtractionRules` | 1×2 = 2 | Diperbaiki | Mahasiswa |
| SEC-006 | Kartu token FCM debug tampil di release | M6/M8 | 2×2 = 4 | Hanya `kDebugMode` | 1×1 = 1 | Diperbaiki | Mahasiswa |
| SEC-007 | Log tidak tersaring & tetap aktif di release (`debugPrint`) | M6 | 2×2 = 4 | `SafeLog` (debug-only + redaksi) | 1×1 = 1 | Diperbaiki | Mahasiswa |
| SEC-008 | Route dari payload push tidak divalidasi | M4 | 2×2 = 4 | Allow-list route | 1×1 = 1 | Diperbaiki | Mahasiswa |
| SEC-009 | APK mudah dibongkar (simbol Dart) | M7 | 2×1 = 2 | `--obfuscate --split-debug-info`, R8 | 2×1 = 2 | Diperbaiki sebagian (obfuscation bukan enkripsi) | Mahasiswa |
| SEC-010 | Dependensi usang | M2 | 1×2 = 2 | `pubspec.lock` di-commit, `flutter pub outdated` dicatat | 1×2 = 2 | **Diterima** (lihat di bawah) | Mahasiswa |
| SEC-011 | Release masih ditandatangani debug key | M7/M8 | 2×3 = **6** | – | 2×3 = 6 | **Terbuka** – butuh upload keystore di CI secret | Mahasiswa |
| SEC-012 | Validasi token/otorisasi hanya simulasi (mock) | M3 | 3×3 = **9** | Di luar aplikasi klien: server wajib memvalidasi JWT, scope, IDOR, rate limit | 3×3 = 9 | **Terbuka** – bergantung backend | Tim backend |
| SEC-013 | Kuota/aturan klien bisa dimodifikasi | M7 | 2×2 = 4 | Aturan penting ditegakkan di server | 2×2 = 4 | **Diterima** untuk lingkup praktikum | Mahasiswa |

## Risiko yang diterima

| ID | Justifikasi | Kapan ditinjau ulang |
|---|---|---|
| SEC-010 | Paket terbaru berada di luar constraint mayor (mis. `riverpod 3.5.0`, `flutter_local_notifications` mayor baru). Upgrade mayor berisiko memecah API di akhir semester; tidak ada advisori keamanan yang diketahui untuk versi terkunci | Awal sprint berikutnya / bila ada advisori |
| SEC-013 | Aplikasi praktikum tanpa backend produksi | Saat backend kampus tersedia |
