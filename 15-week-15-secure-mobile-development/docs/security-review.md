# Security Review – campus_notify

Objek review: `campus_notify` minggu 8 (`08-week-8-mid-project-review/Source Code/campus_notify`, commit `81b68d8`).

> Catatan: kode minggu 8 yang direview di sini adalah versi commit `81b68d8` (sebelum pemeriksaan ulang minggu 1–8). Sebagian temuan (SEC-002, SEC-007, SEC-012, dan folder Android) kemudian juga diperbaiki langsung di folder minggu 8; bukti "sebelum" tetap dapat direproduksi dengan `git show 81b68d8:"08-week-8-mid-project-review/Source Code/campus_notify/lib/data/api_client.dart"`.

Hasil hardening: `15-week-15-secure-mobile-development/Source Code/campus_notify` (versi `1.2.0+4`).

## 1. Alur review

1. **Inventaris** – aset & data (lihat [`threat-model.md`](threat-model.md)).
2. **Review statis** – baca kode, `grep` pola secret, `flutter analyze --fatal-infos`.
3. **Uji dinamis** – probe test yang menjalankan kode minggu 8 apa adanya (refresh loop, route), server HTTPS lokal untuk pinning.
4. **Catat temuan** – tabel di bawah (format ID, temuan, bukti, dampak, kemungkinan, severity, mitigasi, status).
5. **Hardening** – perbaikan kode + konfigurasi Android.
6. **Uji ulang** – test otomatis untuk setiap perbaikan prioritas tinggi.
7. **Perbarui risk register** – [`risk-register.md`](risk-register.md).

Pemeriksaan awal:
```bash
flutter analyze --fatal-infos
flutter test
grep -RIn --exclude-dir=build --exclude-dir=.dart_tool -E "(api[_-]?key|secret|password|token)" lib
unzip -l build/app/outputs/flutter-apk/app-release.apk
```

## 2. Temuan

| ID | Temuan | Bukti (sebelum) | Dampak | Kemungkinan | Severity | Mitigasi (sesudah) | Status |
|---|---|---|---|---|---|---|---|
| SEC-001 | Kredensial tertanam di UI login (M1) | `login_page.dart:18: .login('user@kampus.ac.id', 'password123');` (hasil grep) | Siapa pun yang membongkar APK mendapat akun; semua pengguna login sebagai akun yang sama | Tinggi | **Tinggi** | Form email + kata sandi (`obscureText`, tanpa saran/autocorrect, validasi), pesan error generik | Diperbaiki |
| SEC-002 | Refresh token tanpa batas pada 401 (M3) | Probe kode minggu 8 dengan server yang selalu 401: `refreshCalls=21 requests=21` (dihentikan paksa oleh probe) | Membanjiri server auth, sesi tidak pernah berakhir, mempersulit pencabutan token | Sedang | **Tinggi** | Penanda `auth_retried`: retry maks. 1x; refresh gagal → `clear()` + `onSessionExpired` | Diperbaiki |
| SEC-003 | Base URL hardcoded & HTTP tidak ditolak (M8/M5) | `api_client.dart:7: BaseOptions(baseUrl: 'https://example-campus-api.test')`; manifest tanpa `usesCleartextTraffic`/network config | Salah konfigurasi lingkungan; token bisa terkirim lewat cleartext bila URL diganti `http://` | Sedang | Sedang | `AppConfig.apiBaseUrl` via `--dart-define` + `requireHttps()`; `usesCleartextTraffic="false"`; `network_security_config.xml` (cleartext off, hanya CA sistem) | Diperbaiki |
| SEC-004 | Tidak ada certificate pinning (M5) | Dio memakai `HttpClient` bawaan; CA pengguna dipercaya di beberapa konfigurasi | MITM di Wi-Fi publik dengan CA palsu membaca token | Sedang | Sedang | `createPinnedHttpClient` (`SecurityContext(withTrustedRoots: false)`, `badCertificateCallback → false`), CA di `assets/certs/api_ca.pem` | Diperbaiki (aktif saat API produksi tersedia) |
| SEC-005 | Backup aplikasi aktif (M9) | Manifest default tanpa `allowBackup` (default `true`) | Data aplikasi ikut cloud backup / transfer perangkat | Sedang | Sedang | `allowBackup="false"`, `fullBackupContent="false"`, `dataExtractionRules` | Diperbaiki |
| SEC-006 | Kartu "Debug FCM Token" tampil di release (M6/M8) | `home_page.dart:57: 'Debug FCM Token (Terpotong):'` tanpa cek mode build | Informasi debug terlihat pengguna/penonton layar | Rendah | Rendah | Dibungkus `if (kDebugMode)` | Diperbaiki |
| SEC-007 | Logging tidak aman (M6) | `main.dart:26,69,73: debugPrint(...)` – `debugPrint` tetap mencetak di release (logcat) | Token/email bisa bocor ke logcat bila suatu saat ditambahkan ke pesan | Sedang | Rendah | `SafeLog.d`: hanya debug, redaksi Bearer/JWT/`*_token`/password/api key/email | Diperbaiki |
| SEC-008 | Route dari payload push tidak divalidasi (M4) | Probe kode minggu 8: `"/admin" -> "/admin"`, `"//evil.example.com" -> "//evil.example.com"`, `"pengumuman/../login" -> "/pengumuman/../login"` | Payload push palsu/bocor dapat mengarahkan ke halaman di luar alur yang dimaksud | Sedang | Sedang | Allow-list `^/$` dan `^/pengumuman/\d{1,9}$`, selain itu ke `/` | Diperbaiki |
| SEC-009 | APK tanpa obfuscation (M7) | Build release biasa menyimpan nama simbol Dart | Reverse engineering lebih mudah | Sedang | Rendah | `--obfuscate --split-debug-info=build/symbols`; simbol disimpan terpisah, tidak di-commit | Diperbaiki sebagian |
| SEC-010 | Dependensi tidak diaudit (M2) | Belum ada catatan `pub outdated` | Paket rentan tidak terdeteksi | Rendah | Rendah | Lockfile di-commit, hasil `flutter pub outdated` dicatat | Diterima (lihat risk register) |
| SEC-011 | Release ditandatangani debug key (M7/M8) | `build.gradle.kts`: `signingConfig = signingConfigs.getByName("debug")` | Tidak bisa dipublikasikan; kunci debug tidak rahasia | Tinggi bila dirilis | Sedang | Upload keystore via GitHub Secrets di workflow rilis | **Terbuka** |
| SEC-012 | Test minggu 8 tidak menguji kode aplikasi | `auth_push_test.dart` menguji `FakeTokenStore` buatan test sendiri; `widget_test.dart` kosong | Rasa aman palsu: test hijau walau token store rusak | – | Info | Diganti test nyata: `SecureTokenStore` + `FlutterSecureStorage.setMockInitialValues`, interceptor, pinning, login | Diperbaiki |

## 3. Bukti sebelum/sesudah (3 perbaikan prioritas tinggi)

### SEC-001 – Kredensial tertanam
```text
# sebelum (minggu 8)
$ grep -rnE "password[0-9]*'|login\('" lib
lib/features/auth/presentation/pages/login_page.dart:18:  .login('user@kampus.ac.id', 'password123');
# sesudah (minggu 15): hanya komentar dokumentasi temuan, tidak ada pemanggilan login dengan literal
```
Verifikasi: widget test `tidak ada kredensial bawaan: tombol login tanpa input ditolak` (repository tidak dipanggil), `kata sandi disembunyikan`, `login memakai input pengguna dan menyimpan token`, `login gagal menampilkan pesan generik`.

### SEC-002 – Loop refresh
```text
# sebelum: probe menjalankan buildApiClient minggu 8 apa adanya, server selalu 401
refreshCalls=21 requests=21        ← berhenti hanya karena probe melempar error setelah 20x
# sesudah: test "401 terus-menerus: refresh hanya sekali, sesi dibersihkan"
refreshCalls == 1, header = ['Bearer lama', 'Bearer access-baru-1'], token dihapus, onSessionExpired 1x
```

### SEC-004 – Certificate pinning
Server HTTPS lokal dengan sertifikat `localhost` dari dua CA berbeda (dibuat dengan `openssl`, khusus test):
| Skenario | Hasil |
|---|---|
| Sertifikat dari CA ter-pin | **200 OK** |
| Sertifikat dari "Rogue CA" (simulasi MITM) | **HandshakeException** (ditolak) |
| `HttpClient` biasa ke server CA uji | HandshakeException (pembanding: CA uji tidak dipercaya sistem) |

### Konfigurasi Android (SEC-003, SEC-005)
```diff
 <manifest ...>
+    <uses-permission android:name="android.permission.INTERNET" />
+    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
     <application
         android:label="campus_notify"
         android:name="${applicationName}"
-        android:icon="@mipmap/ic_launcher">
+        android:icon="@mipmap/ic_launcher"
+        android:allowBackup="false"
+        android:fullBackupContent="false"
+        android:dataExtractionRules="@xml/data_extraction_rules"
+        android:usesCleartextTraffic="false"
+        android:networkSecurityConfig="@xml/network_security_config">
```
Tambahan: `FLAG_SECURE` aktif selama layar login terbuka (MethodChannel `campus_notify/secure_screen`), diuji dengan widget test (`enable` saat dibuka, `disable` saat ditutup).

### SEC-009 – Obfuscation (diverifikasi pada APK)
| Build | APK | `libapp.so` arm64 | `SecureTokenStore` / `routeFromMessage` / `_LoginPageState` di biner |
|---|---|---|---|
| `flutter build apk --release` | 48,7 MB | 5.112.712 byte | ADA |
| `+ --obfuscate --split-debug-info=build/symbols` | 46,1 MB | 4.260.744 byte | tidak ada |

Manifest hasil merge (`aapt dump xmltree`): `allowBackup=0x0`, `usesCleartextTraffic=0x0`, `networkSecurityConfig` dan `dataExtractionRules` terpasang. `debuggable` tidak ada (default `false` di release).

### SEC-010 – Audit dependensi (`flutter pub outdated`)
| Paket | Terkunci | Upgradable (patch) | Latest (mayor) |
|---|---|---|---|
| firebase_core | 4.15.0 | 4.15.2 | 5.2.0 |
| firebase_messaging | 16.7.0 | 16.7.1 | 17.1.0 |
| flutter_local_notifications | 22.3.1 | 22.3.3 | 23.0.4 |

Tindak lanjut: `flutter pub upgrade` (patch) + jalankan ulang test pada sprint berikutnya; upgrade mayor diterima sebagai risiko (lihat risk register).

## 4. AI sebagai reviewer

Prompt (konteks sudah disamarkan):
```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: Flutter 3.47, Riverpod 3, Dio 5, flutter_secure_storage 11.2, JWT access/refresh, FCM.
Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024). Untuk tiap temuan berikan
kategori, alasan, dampak, bukti baris kode, langkah verifikasi. Tandai ketidakpastian.
Jangan mengarang API.
[potongan: login_page.dart, api_client.dart, token_store.dart, format.dart, main.dart, AndroidManifest]
```
Sebelum dikirim: tidak ada token asli, kredensial produksi, data pribadi, atau URL privat (semua token di kode adalah mock).

### AI Verification Checklist
| Pertanyaan | Hasil |
|---|---|
| Kode yang dirujuk AI ada di versi sekarang? | Ya, dicek per baris (grep). |
| False positive? | Review pertama AI ikut menandai `Firebase.initializeApp()` tanpa `options` sebagai *security misconfiguration*. **Ditolak**: itu masalah konfigurasi/ketersediaan, bukan keamanan, dan kegagalannya sudah ditangani `try/catch`. Usulan "`clear()` memakai `deleteAll()` terlalu luas" **diterima** → diganti hapus per kunci (dibuktikan test `clear hanya menghapus kunci sesi`). |
| False negative? | Review pertama AI (membaca `main.dart`, `api_client.dart`, `token_store.dart`, `login_page.dart`, `home_page.dart`) belum menemukan SEC-005 (backup), SEC-008 (route push), dan SEC-012 (test vacuous). Ketiganya baru ditemukan saat membaca `format.dart`, manifest hasil regenerasi, dan file test – karena itu review tidak boleh berhenti pada file yang diberikan ke AI. |
| Rekomendasi berlaku untuk versi paket? | AI (dan contoh codelab) menyarankan `AndroidOptions(encryptedSharedPreferences: true)`. **Tidak ada** di flutter_secure_storage 11.2.0 (dicek di source paket); v11 sudah memakai cipher berbasis Keystore sehingga dipakai `AndroidOptions()` default. |
| Perbaikan menimbulkan risiko baru? | `FLAG_SECURE` mengganggu aksesibilitas pembaca layar? Tidak (hanya memblokir tangkapan layar). Pinning menambah risiko outage saat CA rotasi → perlu backup pin (dicatat). |
| Ada test/bukti/dokumentasi resmi? | Setiap perbaikan prioritas tinggi punya test otomatis (lihat hasil di REDMI). |

## 5. Refactoring Challenge

Temuan dipilih: **SEC-002** (prioritas tinggi, terverifikasi dengan probe). Refactor `buildApiClient`:
- `TokenStore` dijadikan interface agar interceptor bisa diuji dengan fake;
- adapter HTTP dapat diinjeksi (`adapter:`) untuk test tanpa jaringan dan untuk pinning;
- logika retry dibatasi satu kali dengan `extra['auth_retried']`, kegagalan refresh membersihkan sesi.

Test: 5 test di `test/api_client_test.dart` (loop 401, sukses setelah refresh, refresh gagal, 403 tanpa refresh, base URL http ditolak).
