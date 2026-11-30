# Laporan Praktikum Minggu 8: Mid-Project Review & Code Review

**Identitas Mahasiswa:**
- **Nama:** Ahmad Falahi
- **NIM:** 244107020152
- **Mata Kuliah:** Pemrograman Mobile
- **Repository:** `08-week-8-mid-project-review`

---

## 1. Tujuan Pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. Menjelaskan Git Flow dan strategi branching (`main`, `develop`, `feature/*`, `fix/*`);
2. Menulis commit dan Pull Request yang berkualitas dan mudah direview;
3. Melakukan peer code review yang konstruktif dengan checklist terstruktur;
4. Menjalankan static analysis dan formatter (`flutter analyze`, `dart format`) hingga bersih;
5. Menilai kesiapan project tengah semester dan menindaklanjuti hasil review;
6. Memverifikasi saran review dari AI sebelum diterapkan.

---

## 2. Konsep Git Flow dan Kolaborasi

### 1. Strategi Branching (Git Flow)

| Branch | Peran Utama | Aturan Kerja |
|---|---|---|
| `main` | Production-ready, stabil dan selalu siap rilis | Dilindungi (*protected*); tidak menerima commit langsung, hanya via release/merge dari `develop` |
| `develop` | Integrasi fitur mingguan | Target default semua Pull Request dari branch fitur |
| `feature/*` | Pengembangan fitur baru spesifik | Dibuat dari `develop`, berumur pendek (< 3 hari), dimerge kembali ke `develop` |
| `fix/*` | Perbaikan bug cepat (*bugfix*) | Berasal dari issue yang jelas, menyertakan test reproduksi |

### 2. Standar Commit Berkualitas (*Conventional Commits*)
Format standar: `tipe(scope): deskripsi singkat`
- **Tipe:** `feat` (fitur baru), `fix` (perbaikan bug), `refactor` (restrukturisasi kode), `test` (pengujian), `docs` (dokumentasi), `chore` (pemeliharaan/tooling).
- **Aturan Emas:** Satu commit memuat satu perubahan logis yang atomik, mudah direview, dan mudah di-*revert*.

---

## 3. Praktikum 1: Hygiene Branch dan Commit

### 1. Hasil Audit Riwayat Commit Proyek
Pemeriksaan riwayat commit menggunakan `git log --oneline -15`:
```text
f06b353 week 7
2575642 Merge branch 'main' of https://github.com/FALAA-1285/244107020152-mobile-course
c6d179c week 6
38c7e43 Created using Colab
3083c9c Week 5
883155b Merge branch 'main' of https://github.com/FALAA-1285/244107020152-mobile-course
39d0884 Praktikum 4
751f7c7 Salah Commit
f2e06c9 Created using Colab
d7e27e8 Created using Colab
e9ff8d7 Delete Pertemuan 2 directory
d9af90b Merge branch 'main' of https://github.com/FALAA-1285/244107020152-mobile-course
2515eaf week3
19ed58e Created using Colab
24ed5f3 week 2
```

**Temuan Masalah:**
1. Seluruh pekerjaan sebelumnya dikomit langsung ke branch `main`.
2. Pesan commit sangat ambigu (misal `"Salah Commit"`, `"week 7"`, `"week 6"`, `"Praktikum 4"`), tidak memuat *scope* dan tidak menjelaskan konteks perubahan.
3. Ketiadaan bukti pengujian pada pesan commit.

### 2. Simulasi Perbaikan 3 Pesan Commit Lama

| Hash | Pesan Lama | Pesan Konvensional Baru | Alasan Perbaikan |
|---|---|---|---|
| `751f7c7` | `Salah Commit` | `fix(notes): perbaiki query database lokal dan penanganan exception` | Menjelaskan perbaikan bug konkret pada modul catatan lokal SQLite alih-alih pesan penyesalan. |
| `c6d179c` | `week 6` | `feat(auth): implementasi silent token refresh dan background FCM push service` | Merinci penambahan fitur keamanan auth token via secure storage dan background messaging handler. |
| `f06b353` | `week 7` | `refactor(arch): terapkan feature-first clean architecture pada auth dan announcements` | Menjelaskan tindakan refactoring pemisahan layer domain, data, dan presentation sesuai standar arsitektur. |

### 3. Penerapan Branching Kerja yang Benar
1. Membuat branch integrasi: `git checkout -b develop`
2. Membuat branch fitur kecil: `git checkout -b feat/announcements-validation`
3. Menerapkan perubahan atomik validasi input pada domain use case beserta unit test.
4. Melakukan commit konvensional yang deskriptif.

---

## 4. Praktikum 2: Pull Request dan Peer Review

### 1. Template Pull Request Siap Review
- **Judul PR:** `feat(announcements): validasi id pengumuman tidak kosong + test`
- **Masalah:** Parameter ID pengumuman berupa string kosong atau whitespace `"   "` tidak divalidasi di awal, menyebabkan eksekusi query sia-sia dan kegagalan tanpa pesan error spesifik.
- **Solusi:** Menambahkan validasi `id.trim().isEmpty` pada Domain Use Case `GetAnnouncementDetail` sebelum memanggil repository, mengembalikan `LocalFailure('ID pengumuman tidak boleh kosong')`.
- **Cara Uji:**
  1. `flutter test test/announcements_usecase_test.dart`
  2. `dart analyze`
- **Referensi Issue:** `Closes #1`

### 2. Checklist Peer Code Review

| Kategori Review | Observasi Temuan | Dampak Teknis | Usulan Konkret | Status |
|---|---|---|---|:---:|
| **Kebenaran 1** | Pengecekan awal hanya `id.isEmpty` | String spasi `"   "` lolos ke repository | Ubah menjadi `id.trim().isEmpty` | **Ditindaklanjuti** |
| **Kebenaran 2** | Penanganan state failure di UI provider | UI berisiko menampilkan stacktrace | Ekstrak `failure.message` ramah pengguna | **Ditindaklanjuti** |
| **Arsitektur** | Validasi diletakkan di domain usecase | Mematuhi Single Responsibility & DIP | Pertahankan validasi di layer domain | **Approved** |
| **Pengujian** | Test awal hanya menguji skenario sukses | Jalur failure validasi belum diuji | Tambahkan test parameter kosong/spasi | **Ditindaklanjuti** |
| **Keterbacaan** | Pesan error berupa hardcoded string | Kurang terpusat untuk lokalisasi | Rencanakan konstanta string pesan | **Dicatat** |

**Keputusan Review:** **APPROVED** setelah perbaikan validasi trimming dan unit test diimplementasikan.

---

## 5. Praktikum 3: Static Analysis, CI & Kesiapan Proyek

### 1. Hasil Verifikasi Mesin Otomatis
- **Static Analysis (`dart analyze` / `flutter analyze`):**
  ```text
  Analyzing campus_notify...
  No issues found! (0 errors, 0 warnings)
  ```
- **Code Formatter (`dart format`):**
  ```text
  Formatted 30 files (0 changed) in 0.09 seconds.
  ```
- **Unit Testing (`flutter test`):**
  ```text
  00:00 +0: GetAnnouncements usecase mengembalikan list pengumuman dengan repository palsu
  00:00 +1: GetAnnouncements usecase menangani failure saat repository gagal
  00:00 +2: GetAnnouncementDetail usecase mengembalikan detail pengumuman yang sesuai
  00:00 +3: GetAnnouncementDetail usecase mengembalikan failure saat id kosong atau spasi
  00:00 +4: routeFromMessage menangani route kosong dan tanpa slash
  00:00 +5: data payload membawa id pengumuman
  00:00 +6: provider auth membaca status login dari token
  00:00 +7: refresh gagal -> sesi dibersihkan (paksa login ulang)
  00:00 +8: LoginUser usecase berhasil mengembalikan session saat kredensial valid
  00:00 +9: LoginUser usecase mengembalikan failure saat password terlalu pendek
  00:00 +10: formatDate mengembalikan tanda strip jika date null
  00:00 +11: formatDate memformat DateTime menjadi YYYY-MM-DD secara presisi
  00:00 +12: routeFromMessage menambahkan leading slash jika belum ada
  00:00 +13: routeFromMessage mempertahankan route jika sudah ada leading slash
  00:00 +14: routeFromMessage mengembalikan default slash jika route kosong atau null
  00:00 +15: Smoke test
  00:00 +16: All tests passed!
  ```

### Pemeriksaan Ulang Setelah Review
Pemeriksaan ulang menemukan masalah yang lolos dari review minggu ini, lalu diperbaiki:

| Temuan | Perbaikan |
|---|---|
| Interpolasi `$...` hilang di beberapa file (halaman pengumuman tidak menampilkan ID, pesan error dan log kosong) | Interpolasi dikembalikan + widget test halaman pengumuman |
| UI menampilkan `Exception: ...` mentah dari provider | Provider melempar `Failure`, UI menampilkan `failure.message` |
| Refresh token tanpa batas saat 401 berulang | Refresh satu kali (`auth_retried`), gagal → sesi dibersihkan |
| Token FCM ter-log/ditampilkan tanpa potongan yang konsisten, `onTokenRefresh` tidak dikirim ke backend | `maskToken()` + `POST /devices` lewat `DeviceRepository`; `HomePage` membaca token lewat `fcmTokenPreviewProvider` |
| Test sesi hanya menguji `FakeTokenStore` buatan test; *Smoke test* kosong | Test `TokenStore`/`authStateProvider`/`buildApiClient` asli + widget test pengumuman |
| Folder `android/` tidak lengkap di repo (tanpa manifest & Gradle) tetapi `.gradle/` dan `local.properties` (path SDK lokal) ikut ter-commit | `android/` dilengkapi dari project minggu 7 (aplikasi sama), cache Gradle & `local.properties` dikeluarkan dari repo, `.gitignore` untuk ios/macos/linux ditambahkan |

```text
PS ...\08-week-8-mid-project-review\Source Code\campus_notify> flutter analyze
Analyzing campus_notify...
No issues found!

PS ...\08-week-8-mid-project-review\Source Code\campus_notify> dart format --output=none --set-exit-if-changed lib test
Formatted 31 files (0 changed)

PS ...\08-week-8-mid-project-review\Source Code\campus_notify> flutter test
00:00 +0: GetAnnouncements usecase mengembalikan list pengumuman dengan repository palsu
00:00 +1: GetAnnouncements usecase menangani failure saat repository gagal
00:00 +2: GetAnnouncementDetail usecase mengembalikan detail pengumuman yang sesuai
00:00 +3: GetAnnouncementDetail usecase mengembalikan failure saat id kosong atau spasi
00:00 +4: routeFromMessage menangani route kosong dan tanpa slash
00:00 +5: data payload membawa id pengumuman
00:00 +6: provider auth membaca status login dari token
00:00 +7: refresh gagal -> sesi dibersihkan (paksa login ulang)
00:00 +8: 401 berulang: refresh hanya sekali lalu sesi dibersihkan
00:00 +9: maskToken tidak pernah menampilkan token penuh
00:00 +10: LoginUser usecase berhasil mengembalikan session saat kredensial valid
00:00 +11: LoginUser usecase mengembalikan failure saat password terlalu pendek
00:01 +12: formatDate mengembalikan tanda strip jika date null
00:01 +13: formatDate memformat DateTime menjadi YYYY-MM-DD secara presisi
00:01 +14: routeFromMessage menambahkan leading slash jika belum ada
00:01 +15: routeFromMessage mempertahankan route jika sudah ada leading slash
00:01 +16: routeFromMessage mengembalikan default slash jika route kosong atau null
00:01 +17: halaman pengumuman menampilkan id dan detail lewat use case
00:01 +18: id kosong menampilkan pesan Failure, bukan exception mentah
00:02 +19: All tests passed!
```

### 2. Otomatisasi CI (`.github/workflows/ci.yml`)
Workflow Continuous Integration diatur pada branch `main` dan `develop` untuk menjalankan verifikasi otomatis setiap kali ada push atau Pull Request:
1. Format code check (`dart format --set-exit-if-changed`)
2. Static analysis (`flutter analyze`)
3. Test runner (`flutter test`)

### 3. Matriks Kesiapan Proyek Tengah Semester

| Dimensi Penilaian | Bukti Kesiapan | Status |
|---|---|:---:|
| **Feature-First Clean Architecture** | Layer `domain`, `data`, dan `presentation` terpisah murni | **Lolos** |
| **Dependency Rule (Grep)** | Presentation steril dari database/Dio; Domain steril dari framework | **Lolos** |
| **Kualitas Kode & Linting** | `dart analyze` bersih tanpa warning/error | **Lolos** |
| **Cakupan Pengujian Unit** | 16/16 unit test lulus menguji fungsionalitas & edge case | **Lolos** |
| **Otomatisasi Penolakan (CI)** | GitHub Actions terkonfigurasi di `.github/workflows/ci.yml` | **Lolos** |
| **Disiplin Git Flow** | Branching terstruktur, PR kecil terverifikasi, commit konvensional | **Lolos** |

---

## 6. AI Challenge: Analisis, Evaluasi & Keputusan Teknis

### 1. Prompt AI Challenge
```text
Review PR Flutter ini sebagai senior Flutter dev.
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod, GoRouter, SQLite + Dio.
Fokus: kebenaran, arsitektur, dan test. Abaikan style.
Berikan 5 temuan teratas + level (blocker/saran)
+ alasan + usulan potongan kode perbaikan.
```

### 2. Ringkasan 5 Temuan AI Reviewer
1. **Validasi Trimming Input (Blocker):** Mengecek `id.trim().isEmpty` pada use case alih-alih hanya `id.isEmpty`.
2. **Edge-Case Test Coverage (Blocker):** Menambah unit test untuk validasi parameter kosong/spasi.
3. **Penggunaan Package Monad `fpdart` (Saran):** Mengganti Dart Record dengan `Either<Failure, T>`.
4. **Pemetaan Failure Ramah di Provider (Saran):** Meng-unwrap failure message agar UI tidak menerima exception mentah.
5. **Pemindahan Validasi ke Model Data (Blocker):** Memindahkan validasi string ID ke factory `AnnouncementModel.fromMap()`.

### 3. Tabel Keputusan Final (Saran AI vs Engineer)

| Temuan AI | Level | Status | Alasan Teknis & Bukti |
|---|:---:|:---:|---|
| Validasi Trimming `id.trim().isEmpty` | Blocker | **DITERIMA** | Mencegah string spasi lolos ke repository. Terbukti meningkatkan kebenaran logika bisnis domain. |
| Menambah Unit Test Edge Case | Blocker | **DITERIMA** | Menjamin jalur failure terlindungi dari regresi. Terbukti dengan bertambahnya test menjadi 16 lulus. |
| Migrasi ke Package `fpdart` | Saran | **DITOLAK** | Dart 3 Records sudah menyediakan tipe kembalian murni tanpa perlu menambah dependensi eksternal (*zero extra dependencies*). |
| Pemetaan Failure Ramah di UI | Saran | **DITERIMA** | Menjamin presentation hanya menyajikan pesan kesalahan yang ramah pengguna. |
| Memindahkan Validasi ke Data Model | Blocker | **DITOLAK KERAS** | **Melanggar Clean Architecture.** Validasi bisnis adalah kewenangan *Domain Use Case*, bukan *Data Model*. Memindahkannya ke model akan membocorkan logika bisnis ke lapisan infrastruktur data. |

Dokumentasi rinci perdebatan teknis ini tercatat di `docs/ai-review-vs-keputusan.md`.

---

## 7. Bukti Tangkapan Layar (Screenshots)

Berikut bukti tangkapan layar pengujian mesin, hygiene Git, dan otomatisasi CI:

### 1. Audit Riwayat Git
![Audit Riwayat Git](Screenshots/01-git-log-audit.png)

### 2. Struktur Branch Git Flow
![Struktur Branch Git Flow](Screenshots/02-git-branch-flow.png)

### 3. Static Analysis Bersih
![Static Analysis Bersih](Screenshots/03-flutter-analyze-clean.png)

### 4. Code Formatter Rapi
![Code Formatter Rapi](Screenshots/04-dart-format.png)

### 5. Unit Test Hijau (16 Passed)
![Unit Test Hijau](Screenshots/05-flutter-test-pass.png)

### 6. Otomatisasi CI Workflow
![Otomatisasi CI Workflow](Screenshots/06-ci-workflow.png)

---

## 8. Refleksi

**1. Apa beda LGTM buta dengan approve yang bertanggung jawab? Apa risikonya bagi tim?**
- **LGTM Buta:** Menyetujui PR secara cepat tanpa menarik kode (*checkout*), tanpa membaca detail baris perubahan, dan tanpa menjalankan test atau analisis mandiri. Risikonya sangat berbahaya: bug tersembunyi, kebocoran dependensi arsitektur, *memory leak*, dan regresi fungsi akan lolos ke branch utama (*develop/main*), merugikan seluruh tim saat rilis.
- **Approve Bertanggung Jawab:** Reviewer secara teliti memeriksa kebenaran fungsional, edge-case, kepatuhan arsitektur, dan kecukupan unit test. Reviewer turut bertanggung jawab atas kode yang di-merge ke dalam basis kode bersama.

**2. Kapan komentar wajib berstatus *request changes*, dan kapan cukup saran?**
- **Wajib *Request Changes*:** Ketika ditemukan masalah fundamental yang berpotensi merusak sistem, seperti pelanggaran aturan arsitektur (misal: widget mengakses database langsung), bug kebenaran logika (seperti validasi lolos pada string spasi), *null safety issue*, atau ketiadaan unit test pada fitur baru yang krusial. PR tidak boleh dimerge sebelum masalah ini diperbaiki.
- **Cukup Berstatus Saran (*Nit/Suggestion*):** Untuk hal-hal yang bersifat peningkatan minor, seperti alternatif penamaan variabel yang lebih deskriptif, usulan refaktor jangka panjang, atau optimasi kecil yang tidak memengaruhi kebenaran fungsional maupun keamanan aplikasi.

**3. Bagian mana dari review AI yang Anda tolak atau sederhanakan, dan mengapa?**
Saya menolak usulan AI yang menyarankan penambahan package pihak ketiga `fpdart` untuk menggantikan fitur bawaan *Dart Records*, serta menolak keras usulan AI untuk memindahkan validasi input ke *Data Model*. Usulan kedua ditolak karena secara fatal melanggar *Dependency Rule* dan *Separation of Concerns*: aturan validasi adalah tanggung jawab *Domain Use Case*. Menerima saran tersebut mentah-mentah akan membocorkan aturan bisnis ke lapisan data dan merusak independensi domain.

**4. Satu hal konkret yang Anda perbaiki setelah review sejawat — apa dampaknya?**
Hal konkret yang diperbaiki adalah penambahan trimming `.trim()` pada validasi string ID serta penambahan unit test edge-case untuk parameter whitespace pada `GetAnnouncementDetail`. Dampaknya, aplikasi terhindar dari bug pencarian dengan ID spasi kosong yang tidak valid dan jalur kegagalan (*failure path*) kini terverifikasi otomatis oleh test runner (16/16 lulus).
