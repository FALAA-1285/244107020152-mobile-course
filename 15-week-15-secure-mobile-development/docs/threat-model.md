# Threat Model – campus_notify

Aplikasi: `Source Code/campus_notify` (pengumuman kampus + login + push FCM), lanjutan minggu 6–8.

## 1. Empat pertanyaan threat modeling

| Pertanyaan | Jawaban singkat |
|---|---|
| **Aset** apa yang dilindungi? | Token akses/refresh, kredensial login, token FCM, data akademik di pengumuman, integritas navigasi dari notifikasi |
| **Pelaku** siapa? | Pencuri/peminjam ponsel, aplikasi lain di perangkat, penyerang di Wi-Fi publik (MITM), pengirim payload push palsu/bocor, orang yang membongkar APK |
| **Jalur serangan**? | Baca storage/backup, intersep HTTPS dengan CA palsu, ekstrak string dari APK, log/logcat, deep link dari payload push, refresh token berulang |
| **Kontrol** apa? | Secure storage, HTTPS + pinning, `--dart-define` tanpa secret, redaksi log, allow-list route, batas retry refresh, hardening build |

Prioritas = Likelihood (1–3) x Impact (1–3): 7–9 tinggi, 4–6 sedang, 1–3 rendah.

## 2. Tabel aset, ancaman, kontrol, risiko awal

| # | Aset | Ancaman | Kontrol (sesudah) | L | I | Risiko awal |
|---|---|---|---|---|---|---|
| A1 | Kredensial login | Kredensial tertanam di kode (`login('user@kampus.ac.id','password123')`) dapat dibaca siapa pun yang membongkar APK | Form login, tidak ada kredensial bawaan (SEC-001) | 3 | 3 | **9 Tinggi** |
| A2 | Access/refresh token | Loop 401 → refresh → retry tanpa batas membanjiri server auth dan menyulitkan pencabutan sesi | Retry maksimal sekali, sesi dibersihkan + callback kedaluwarsa (SEC-002) | 2 | 3 | **6 Sedang** |
| A3 | Token & data di jaringan | MITM dengan CA palsu di Wi-Fi publik | HTTPS wajib (`requireHttps`), cleartext dimatikan, CA pinning (SEC-003, SEC-004) | 2 | 3 | **6 Sedang** |
| A4 | Data aplikasi di perangkat | Backup otomatis Android menyalin data aplikasi | `android:allowBackup="false"` (SEC-005) | 2 | 2 | 4 Sedang |
| A5 | Token FCM | Ditampilkan di UI (kartu debug) dan berpotensi tercetak di log | Kartu hanya di debug build, log lewat `SafeLog` (SEC-006, SEC-007) | 2 | 2 | 4 Sedang |
| A6 | Navigasi aplikasi | Payload push berisi route sembarang (`/admin`, `//evil`) | Allow-list route (SEC-008) | 2 | 2 | 4 Sedang |
| A7 | Logika & string aplikasi | Reverse engineering APK | `--obfuscate --split-debug-info`, R8 (SEC-009) | 2 | 1 | 2 Rendah |
| A8 | Dependensi | Paket usang/rentan | `flutter pub outdated`, `pub deps` dicatat, lockfile di-commit (SEC-010) | 1 | 2 | 2 Rendah |

## 3. Batas kepercayaan (trust boundaries)

```text
[Pengguna] → [UI Flutter] → [Riverpod/use case] → [Dio + interceptor] ==HTTPS+pin==> [API kampus]
                    ↑                                   ↑
          [Payload FCM (luar)]               [Secure storage: Keystore/Keychain]
```

Semua data yang melewati batas (payload FCM, respons API, input form) divalidasi sebelum dipakai.
