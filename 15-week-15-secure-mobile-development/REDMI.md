# Secure Mobile Development
Tujuan pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. menjelaskan OWASP Mobile Top 10 (2024) dan memetakannya ke aplikasi Flutter;
2. menyimpan token dengan secure storage;
3. mengelola secrets tanpa menaruhnya di kode/Git;
4. menerapkan keamanan API, certificate pinning, dan hardening release;
5. melakukan privacy review, data minimization, dan risk register;
6. memakai AI sebagai reviewer dengan verifikasi manual.

---
### Konsep

#### OWASP Mobile Top 10 (2024) → temuan di campus_notify
| Kode | Kategori | Temuan di proyek |
|---|---|---|
| M1 | Improper Credential Usage | SEC-001 kredensial tertanam di `LoginPage` |
| M2 | Inadequate Supply Chain Security | SEC-010 dependensi belum diaudit |
| M3 | Insecure Authentication/Authorization | SEC-002 loop refresh token tanpa batas |
| M4 | Insufficient Input/Output Validation | SEC-008 route payload push tidak divalidasi |
| M5 | Insecure Communication | SEC-003 HTTP tidak ditolak, SEC-004 tanpa pinning |
| M6 | Inadequate Privacy Controls | SEC-006 kartu token debug, SEC-007 log |
| M7 | Insufficient Binary Protections | SEC-009 tanpa obfuscation, SEC-011 debug signing |
| M8 | Security Misconfiguration | SEC-003 base URL hardcoded |
| M9 | Insecure Data Storage | SEC-005 backup aktif |
| M10 | Insufficient Cryptography | Tidak ada kriptografi buatan sendiri; token di Keystore lewat `flutter_secure_storage` |

#### Threat modeling
Empat pertanyaan: aset apa, pelaku siapa, jalur serangan apa, kontrol apa. Prioritas = likelihood × impact. Hasil: [`docs/threat-model.md`](docs/threat-model.md) (8 aset).

#### Klasifikasi penyimpanan
| Tempat | Untuk | Di campus_notify |
|---|---|---|
| SharedPreferences | Preferensi non-sensitif | – |
| File/cache | Data publik | – |
| Secure storage | Token, kunci, data sensitif kecil | Access & refresh token (`SecureTokenStore`) |
| Backend | Rahasia (API secret, signing) | Validasi JWT, refresh, otorisasi |

#### Lokasi secrets
| Lokasi | Aman? |
|---|---|
| Hardcoded di Dart | ✘ (SEC-001 ditemukan di sini) |
| `.env` yang di-commit | ✘ |
| `--dart-define` | Konfigurasi, **bukan** rahasia (terbukti bisa diekstrak dari APK di minggu 13) |
| CI/CD secret | ✔ untuk build/signing |
| Secret manager backend | ✔ paling aman |

---
### Praktikum
Objek: **campus_notify minggu 8** (proyek sendiri). Hasil hardening: `Source Code/campus_notify` versi `1.2.0+4`. Folder `android/` minggu 8 tidak ada di repository, sehingga diregenerasi dengan `flutter create --platforms=android .` lalu di-hardening.

#### Bukti awal (sebelum) – kode minggu 8 dijalankan apa adanya

> Catatan: kode minggu 8 yang direview di sini adalah versi commit `81b68d8` (sebelum pemeriksaan ulang minggu 1–8). Sebagian temuan (SEC-002, SEC-007, SEC-012, dan folder Android) kemudian juga diperbaiki langsung di folder minggu 8; bukti "sebelum" tetap dapat direproduksi dengan `git show 81b68d8:"08-week-8-mid-project-review/Source Code/campus_notify/lib/data/api_client.dart"`.

![alt text](screenshots/03-bukti-temuan-kode-minggu-8.png)

#### Praktikum A – Penyimpanan token
```dart
abstract interface class TokenStore {
  Future<void> save({required String access, required String refresh});
  Future<String?> readAccess();
  Future<String?> readRefresh();
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage(
        aOptions: AndroidOptions(),   // v11: cipher berbasis Android Keystore
        iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
      );
  ...
  @override
  Future<void> clear() async {          // hanya kunci sesi, bukan deleteAll()
    await _storage.delete(key: accessKey);
    await _storage.delete(key: refreshKey);
  }
}
```
Catatan verifikasi: opsi `AndroidOptions(encryptedSharedPreferences: true)` pada contoh codelab **tidak ada** di `flutter_secure_storage` 11.2.0 (dicek di source paket); v11 sudah memakai enkripsi berbasis Keystore secara default.

Siklus token: access token pendek, refresh token di secure storage, **retry setelah refresh maksimal sekali**, refresh gagal → token dihapus + sesi kedaluwarsa, logout menghapus token (diuji: `readAccess()` → `null`).

#### Praktikum B – Secrets dan konfigurasi
```dart
static const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL', defaultValue: 'https://staging.api.kampus.test');
```
```bash
flutter run --dart-define=API_BASE_URL=https://staging.api.kampus.test
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.kampus.test
```
`AppConfig.requireHttps()` menolak URL `http://`. Kredensial login kini hanya berasal dari form (SEC-001).

#### Praktikum C – Komunikasi
- `android:usesCleartextTraffic="false"` + `network_security_config.xml` (cleartext off, hanya CA sistem; CA buatan pengguna tidak dipercaya).
- Certificate pinning tingkat CA dengan Dio:
```dart
HttpClient createPinnedHttpClient(List<int> caPem) {
  final context = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(caPem);
  return HttpClient(context: context)
    ..badCertificateCallback = (cert, host, port) => false;   // tidak pernah "true"
}
IOHttpClientAdapter createPinnedAdapter(List<int> caPem) =>
    IOHttpClientAdapter(createHttpClient: () => createPinnedHttpClient(caPem));
```
CA dimuat dari `assets/certs/api_ca.pem`. Diuji dengan server HTTPS lokal dan dua CA buatan `openssl` (khusus test):

![alt text](screenshots/04-uji-certificate-pinning.png)

Catatan: siapkan backup pin dan rencana rotasi; jangan pin domain pihak ketiga (Firebase).

#### Praktikum D – Hardening release
```bash
flutter build apk --release --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```
![alt text](screenshots/05-hardening-release-apk.png)

| Build | APK | `libapp.so` arm64 | Nama kelas/fungsi Dart (`SecureTokenStore`, `routeFromMessage`, `_LoginPageState`) |
|---|---|---|---|
| Tanpa obfuscation | 48,7 MB | 5.112.712 byte | **Terbaca** |
| `--obfuscate --split-debug-info` | 46,1 MB | 4.260.744 byte | **Tidak terbaca** |

- File simbol (`build/symbols/app.android-*.symbols`) disimpan terpisah dan **tidak di-commit**; dibutuhkan untuk membaca stack trace (`flutter symbolize`).
- String `password123` / `user@kampus.ac.id` tidak ada di APK.
- Manifest hasil merge di APK: `allowBackup=false`, `usesCleartextTraffic=false`, `networkSecurityConfig` & `dataExtractionRules` terpasang, versi `1.2.0` (code 4).
- Build pertama **gagal**: `Dependency ':flutter_local_notifications' requires core library desugaring to be enabled` (folder Android minggu 8 tidak ada di repo, jadi konfigurasinya hilang). Diperbaiki dengan `isCoreLibraryDesugaringEnabled = true` + `desugar_jdk_libs:2.1.4` sesuai README plugin.
- Permission hasil merge plugin (FCM, notifikasi): `WAKE_LOCK`, `ACCESS_NETWORK_STATE`, `VIBRATE`, `c2dm.permission.RECEIVE` – ditinjau, dibutuhkan FCM/notifikasi. Komponen exported: `MainActivity` (launcher), receiver FCM (dilindungi permission `c2dm.SEND`), `ProfileInstallReceiver` (androidx, dilindungi `DUMP`).
- Obfuscation **bukan** enkripsi: string literal dan logika tetap bisa dianalisis; rahasia tetap tidak boleh ada di aplikasi.

Konfigurasi Android:
| Pengaturan | Nilai |
|---|---|
| `allowBackup` / `fullBackupContent` | `false` |
| `dataExtractionRules` | semua domain dikecualikan dari cloud backup & device transfer |
| `usesCleartextTraffic` | `false` |
| `networkSecurityConfig` | cleartext off, trust anchor sistem saja |
| Permission | hanya `INTERNET`, `POST_NOTIFICATIONS` |
| `FLAG_SECURE` | aktif saat layar login terbuka (MethodChannel `campus_notify/secure_screen`) |
| `debuggable` | `false` otomatis di build release |

#### Privasi dan logging
- `SafeLog.d()` hanya aktif di debug (`debugPrint` tetap mencetak di release) dan menyamarkan `Bearer …`, JWT, `*_token=…`, `password=…`, `api_key: …`, email.
- Kartu "Debug FCM Token" hanya tampil di build debug.
- Payload push hanya boleh membuka route di allow-list (`/`, `/pengumuman/<angka>`).
- Mengacu UU No. 27 Tahun 2022 (PDP): tujuan terbatas, minimisasi data, retensi pendek untuk data terbatas (token).

#### Hasil Run
| Login tanpa kredensial bawaan | Login gagal (pesan generik) |
|---|---|
| ![alt text](screenshots/01-login-validasi-tanpa-kredensial-bawaan.png) | ![alt text](screenshots/02-login-gagal-pesan-generik.png) |

> Screenshot UI dirender dari widget aplikasi (`screenshot_test/`); gambar bukti lain adalah render output terminal asli.

---
### Alur Review dan Temuan
Inventaris → review statis → uji dinamis → catat temuan → hardening → uji ulang → perbarui risk register.

| ID | Temuan | Severity | Status |
|---|---|---|---|
| SEC-001 | Kredensial tertanam (`'password123'`) | Tinggi | Diperbaiki |
| SEC-002 | Loop refresh token tanpa batas (21 refresh pada probe) | Tinggi | Diperbaiki |
| SEC-003 | Base URL hardcoded, HTTP tidak ditolak | Sedang | Diperbaiki |
| SEC-004 | Tanpa certificate pinning | Sedang | Diperbaiki |
| SEC-005 | Backup aplikasi aktif | Sedang | Diperbaiki |
| SEC-006 | Kartu token debug di release | Rendah | Diperbaiki |
| SEC-007 | `debugPrint` tanpa redaksi di release | Rendah | Diperbaiki |
| SEC-008 | Route payload push tidak divalidasi | Sedang | Diperbaiki |
| SEC-009 | Tanpa obfuscation | Rendah | Diperbaiki sebagian |
| SEC-010 | Dependensi belum diaudit | Rendah | Diterima |
| SEC-011 | Release ditandatangani debug key | Sedang | **Terbuka** |
| SEC-012 | Test minggu 8 tidak menguji kode aplikasi | Info | Diperbaiki |

Detail bukti sebelum/sesudah: [`docs/security-review.md`](docs/security-review.md) · Risk register: [`docs/risk-register.md`](docs/risk-register.md)

---
### AI Prompt Challenge
```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: Flutter 3.47, Riverpod 3, Dio 5, flutter_secure_storage 11.2, JWT access/refresh, FCM.
Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024). Untuk tiap temuan berikan
kategori, alasan, dampak, bukti baris kode, langkah verifikasi. Tandai ketidakpastian.
Jangan mengarang API.
[potongan kode yang sudah disamarkan]
```

#### AI Verification Checklist
- [x] **Kode yang dirujuk ada di versi sekarang** – dicek dengan grep per baris.
- [x] **False positive** – "`Firebase.initializeApp()` tanpa options = misconfiguration keamanan" ditolak (masalah ketersediaan, sudah ditangani try/catch).
- [x] **False negative** – review pertama AI tidak menemukan SEC-005, SEC-008, SEC-012; ditemukan saat membaca file lain (manifest, `format.dart`, test).
- [x] **Rekomendasi berlaku untuk versi paket** – `encryptedSharedPreferences` tidak ada di flutter_secure_storage 11.2.0 → tidak dipakai.
- [x] **Perbaikan tidak menimbulkan risiko baru** – pinning menambah risiko outage saat rotasi CA → dicatat perlunya backup pin.
- [x] **Ada test/bukti** – setiap perbaikan prioritas tinggi punya test otomatis (lihat di bawah).

---
### Refactoring Challenge
Temuan prioritas tinggi **SEC-002** (loop refresh) direfactor: `TokenStore` menjadi interface, adapter HTTP bisa diinjeksi, retry dibatasi satu kali dengan `extra['auth_retried']`, kegagalan refresh membersihkan sesi dan memanggil `onSessionExpired`. Bukti: probe minggu 8 `refreshCalls=21` → test sesudah `refreshCalls == 1`.

---
### Testing
| Jenis | Test |
|---|---|
| Unit | `SecureTokenStore` (simpan, logout → `null`, `clear` tidak menghapus data lain), `SafeLog.redact`, `AppConfig.requireHttps`, allow-list route |
| Unit (jaringan palsu) | Interceptor: 401 terus-menerus, 401 → sukses setelah refresh, refresh gagal, 403 tanpa refresh, base URL http ditolak |
| Integrasi lokal (TLS nyata) | Pinning: CA ter-pin diterima, CA penyerang ditolak, pembanding HttpClient biasa |
| Widget | Login tanpa kredensial bawaan, kata sandi tersembunyi, login memakai input pengguna, pesan gagal generik, `FLAG_SECURE` enable/disable, halaman pengumuman menampilkan ID & pesan `Failure` |
| Uji negatif | 401/403, token dicabut (refresh gagal), route berbahaya, URL http |

Unit test tidak membuktikan keamanan perangkat; konfigurasi Android tetap perlu dicek pada APK dan perangkat nyata.

#### Hasil Testing
```text
PS ...\15-week-15-secure-mobile-development\Source Code\campus_notify> flutter analyze --fatal-infos
Analyzing campus_notify...
No issues found! (ran in 38.0s)

PS ...\15-week-15-secure-mobile-development\Source Code\campus_notify> flutter test
00:00 +0: GetAnnouncements usecase mengembalikan list pengumuman dengan repository palsu
00:00 +1: GetAnnouncements usecase menangani failure saat repository gagal
00:00 +2: GetAnnouncementDetail usecase mengembalikan detail pengumuman yang sesuai
00:00 +3: GetAnnouncementDetail usecase mengembalikan failure saat id kosong atau spasi
00:00 +4: halaman pengumuman menampilkan id dan detail lewat use case
00:01 +5: id kosong menampilkan pesan Failure, bukan exception mentah
00:02 +6: 401 terus-menerus: refresh hanya sekali, sesi dibersihkan
00:02 +7: 401 lalu sukses setelah refresh: request diulang dengan token baru
00:02 +8: refresh gagal: token dihapus dan sesi kedaluwarsa
00:02 +9: 403 tidak memicu refresh (bukan masalah autentikasi)
00:02 +10: base URL http ditolak
00:02 +11: routeFromMessage (allow-list payload push) route sah diterima, tanpa slash dinormalisasi
00:02 +12: routeFromMessage (allow-list payload push) route di luar allow-list dikembalikan ke beranda
00:02 +13: SecureTokenStore menyimpan dan membaca token
00:02 +14: SecureTokenStore logout menghapus token sehingga readAccess null
00:02 +15: SecureTokenStore clear hanya menghapus kunci sesi, bukan data lain
00:02 +16: LoginUser usecase berhasil mengembalikan session saat kredensial valid
00:02 +17: LoginUser usecase mengembalikan failure saat password terlalu pendek
00:03 +18: formatDate mengembalikan tanda strip jika date null
00:03 +19: formatDate memformat DateTime menjadi YYYY-MM-DD secara presisi
00:03 +20: routeFromMessage menambahkan leading slash jika belum ada
00:03 +21: routeFromMessage mempertahankan route jika sudah ada leading slash
00:03 +22: routeFromMessage mengembalikan default slash jika route kosong atau null
00:03 +23: tidak ada kredensial bawaan: tombol login tanpa input ditolak
00:04 +24: kata sandi disembunyikan
00:04 +25: login memakai input pengguna dan menyimpan token
00:04 +26: login gagal menampilkan pesan generik
00:04 +27: layar login mengaktifkan FLAG_SECURE dan melepasnya saat ditutup
00:05 +28: asset api_ca.pem sama dengan CA yang di-pin
00:05 +29: server dengan sertifikat dari CA ter-pin diterima
00:05 +30: server dengan sertifikat CA lain (MITM) ditolak
00:05 +31: HttpClient biasa juga menolak CA asing (pembanding)
00:05 +32: SafeLog.redact menyamarkan header Authorization Bearer
00:05 +33: SafeLog.redact menyamarkan JWT di mana pun
00:05 +34: SafeLog.redact menyamarkan password, token, dan api key dalam pasangan key=value
00:05 +35: SafeLog.redact menyamarkan email
00:05 +36: SafeLog.redact pesan biasa tidak berubah
00:05 +37: AppConfig.requireHttps default base URL memakai https
00:05 +38: AppConfig.requireHttps menolak http dan URL rusak
00:05 +39: All tests passed!
```

---
### Tugas Minggu 15
1. `docs/threat-model.md` (≥ 5 aset). ✔ 8 aset
2. `docs/security-review.md` (temuan + bukti). ✔ 12 temuan
3. `docs/risk-register.md` (termasuk risiko yang diterima). ✔
4. Minimal 3 perbaikan nyata dengan bukti sebelum/sesudah. ✔ SEC-001, SEC-002, SEC-004 (+ 7 lainnya)
5. Hardening nyata: secure storage, secrets, redaksi log, konfigurasi build/jaringan. ✔
6. Test/bukti untuk perbaikan prioritas tinggi. ✔
7. Screenshot tanpa token/kredensial/data pribadi. ✔ (semua token di kode adalah mock)

#### Mini Project (terbuka) – skenario aplikasi kampus
| Item | Isi |
|---|---|
| 3 aset kritis | Token sesi, kredensial login, integritas pengumuman/notifikasi |
| Ancaman | Ekstraksi APK, MITM Wi-Fi kampus, payload push palsu |
| 2 kontrol wajib | Secure storage + refresh terbatas; HTTPS + pinning |
| 2 risiko diterima | Dependensi belum upgrade mayor (SEC-010); aturan klien bisa dimodifikasi (SEC-013) |
| Rencana verifikasi 1 sprint | Uji di perangkat Android (backup off, FLAG_SECURE, cleartext ditolak), MobSF pada APK sendiri, review backend JWT/IDOR |
| Trade-off | Pinning ↔ risiko outage rotasi CA; FLAG_SECURE ↔ pengguna tidak bisa screenshot layar login; obfuscation ↔ stack trace perlu simbol |

#### Cara Menjalankan
```bash
cd "15-week-15-secure-mobile-development/Source Code/campus_notify"
flutter pub get
flutter run --dart-define=API_BASE_URL=https://staging.api.kampus.test
flutter test
flutter build apk --release --obfuscate --split-debug-info=build/symbols --dart-define=API_BASE_URL=https://api.kampus.test
```

---
### Refleksi
**1. Risiko apa yang paling berdampak dan mengapa?**
Kredensial yang tertanam di `LoginPage` (SEC-001). Siapa pun yang membongkar APK langsung mendapatkan akun, dan karena tombol login selalu memakai akun yang sama, semua pengguna berbagi identitas sehingga otorisasi di server menjadi tidak bermakna. Dampaknya tinggi dan kemungkinannya tinggi (APK mudah dibongkar).

**2. Kontrol apa yang gagal atau belum ada, dan bagaimana prioritasnya?**
Yang gagal: batas retry refresh token (loop 21x pada probe) dan validasi route dari push. Yang belum ada: signing dengan upload key (SEC-011) dan validasi token/otorisasi di backend (SEC-012 di risk register). Prioritas berikutnya adalah upload keystore di CI secret, lalu memastikan backend memvalidasi JWT dan mencegah IDOR, karena kontrol di klien saja tidak cukup.

**3. Bagian AI mana yang ditolak dan mengapa?**
Saran memakai `AndroidOptions(encryptedSharedPreferences: true)` ditolak karena opsi tersebut tidak ada di `flutter_secure_storage` 11.2.0 yang dipakai; versi ini sudah memakai enkripsi berbasis Keystore. Penandaan `Firebase.initializeApp()` tanpa options sebagai masalah keamanan juga ditolak karena itu masalah konfigurasi yang sudah ditangani.

**4. Risiko sisa apa yang diterima dan apa justifikasinya?**
Dependensi yang belum di-upgrade mayor (SEC-010) diterima karena upgrade mayor di akhir semester berisiko merusak API dan tidak ada advisori keamanan yang diketahui untuk versi terkunci. Aturan yang hanya ditegakkan di klien (SEC-013) diterima untuk lingkup praktikum tanpa backend produksi. Keduanya dijadwalkan ditinjau ulang pada sprint berikutnya.
