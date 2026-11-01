# Checklist Peer Review & Audit Kesiapan Proyek Tengah Semester

Dokumen ini memuat audit riwayat Git, perbaikan pesan commit, template Pull Request, checklist peer code review sejawat, dan penilaian kesiapan tengah semester (Mid-Project Review) untuk proyek portofolio Flutter.

---

## 1. Audit Riwayat Git (Praktikum 1)

### Riwayat Commit Sebelum Audit (`git log --oneline -15`)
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

### Identifikasi Masalah Hygiene Git:
1. **Commit Langsung ke `main`**: Semua pekerjaan sebelumnya dikomit langsung ke branch `main` tanpa integrasi bertahap melalui branch `develop` atau branch fitur terisolasi.
2. **Pesan Commit Tidak Konvensional**: Pesan commit seperti `"Salah Commit"`, `"week 7"`, `"week 6"`, `"Praktikum 4"` sangat ambigu, tidak menjelaskan *apa* yang diubah, *di mana* lokasinya, dan *alasan* perubahannya.
3. **Ketiadaan Scope dan Bukti Uji**: Pesan tidak mematuhi standar *Conventional Commits* (`type(scope): description`) sehingga riwayat perubahan sulit ditelusuri atau di-*revert*.

### Tabel Simulasi Perbaikan 3 Pesan Commit Lama

| Hash Commit | Pesan Lama | Pesan Konvensional Baru | Alasan Perubahan |
|---|---|---|---|
| `751f7c7` | `Salah Commit` | `fix(notes): perbaiki query database lokal dan penanganan exception` | Menjelaskan perbaikan bug konkret pada modul catatan lokal SQLite alih-alih pesan penyesalan yang tidak bermakna bagi tim. |
| `c6d179c` | `week 6` | `feat(auth): implementasi silent token refresh dan background FCM push service` | Merinci penambahan fitur keamanan auth token via secure storage dan background messaging handler. |
| `f06b353` | `week 7` | `refactor(arch): terapkan feature-first clean architecture pada auth dan announcements` | Menjelaskan tindakan refactoring pemisahan layer domain, data, dan presentation sesuai standar arsitektur. |

---

## 2. Template Pull Request (Praktikum 2)

```markdown
### Judul
feat(announcements): validasi id pengumuman tidak kosong + test

### Deskripsi Masalah
Pemanggilan detail pengumuman dengan parameter ID string kosong atau karakter whitespace menyebabkan pencarian ke repository tanpa validasi awal di domain, yang memicu kegagalan tak terdefinisi tanpa pesan error spesifik ke pengguna.

### Solusi Teknis
1. Menambahkan validasi bisnis pada Use Case `GetAnnouncementDetail` (`domain/usecases/get_announcement_detail.dart`).
2. Jika parameter `id.trim().isEmpty`, use case langsung mengembalikan `LocalFailure('ID pengumuman tidak boleh kosong')` tanpa memanggil data repository.
3. Menyertakan unit test komprehensif untuk memverifikasi jalur kegagalan dan keberhasilan validasi.

### Cara Pengujian
1. Jalankan unit test domain use case:
   `flutter test test/announcements_usecase_test.dart`
2. Jalankan static analysis:
   `dart analyze` atau `flutter analyze`
3. Uji coba UI detail pengumuman via deep link atau route parameter `/pengumuman/1`.

### Tangkapan Layar (Bukti Uji)
- `Screenshots/01-pr-test-pass.png` (Hasil 16/16 unit test hijau)
- `Screenshots/02-pr-analyze-clean.png` (Hasil static analysis bersih tanpa error)

Closes #1
```

---

## 3. Checklist Peer Code Review (Praktikum 2)

**Reviewer:** Peer Reviewer (Pair Programming / Senior Review)  
**Branch Target:** `develop` $\leftarrow$ `feat/announcements-validation`  
**Status Keputusan:** **APPROVED** (setelah saran perbaikan kebenaran dan test diimplementasikan)

### A. Temuan Kebenaran (Correctness & Edge Cases)
1. **Observasi:** Pengecekan awal hanya menggunakan `id.isEmpty`.  
   **Dampak:** String yang berisi spasi kosong (`"   "`) lolos dari validasi dan tetap dikirim ke data repository.  
   **Usulan Konkret:** Gunakan `id.trim().isEmpty` agar whitespace diperlakukan sebagai string kosong.  
   *Tindak Lanjut:* Diperbaiki di use case `GetAnnouncementDetail`.
2. **Observasi:** Penanganan error state pada Riverpod provider saat menerima `Failure`.  
   **Dampak:** UI menampilkan pesan error generik `Exception: ...` jika failure tidak di-unwrap dengan baik.  
   **Usulan Konkret:** Pastikan `announcementDetailProvider` meng-unwrap `result.failure?.message` agar ramah pengguna.  
   *Tindak Lanjut:* Ditindaklanjuti pada presentation provider.

### B. Temuan Arsitektur (Clean Architecture & Dependency Rule)
1. **Observasi:** Validasi ditempatkan langsung di Domain Use Case `GetAnnouncementDetail`, bukan di widget UI atau model data.  
   **Dampak Positif:** Mematuhi aturan *Single Responsibility Principle* (SRP) dan *Dependency Inversion Principle* (DIP). Aturan bisnis tidak bergantung pada Flutter UI dan dapat diuji murni via unit test.  
   **Keputusan:** Pertahankan pola ini.

### C. Temuan Test (Test Coverage)
1. **Observasi:** Pengujian unit sebelumnya hanya menguji skenario sukses (`id == '1'`). Belum ada test untuk parameter kosong atau spasi.  
   **Dampak:** Jalur kegagalan validasi belum terlindungi dari regresi di masa depan.  
   **Usulan Konkret:** Tambahkan unit test:
   `test('GetAnnouncementDetail mengembalikan failure saat id kosong atau hanya spasi')`.  
   *Tindak Lanjut:* Test ditambahkan dan lulus (16/16 passed).

### D. Saran Keterbacaan & Pemeliharaan (Readability)
1. **Observasi:** Pesan string error `'ID pengumuman tidak boleh kosong'` ditulis secara literal (*hardcoded*).  
   **Usulan Konkret:** Untuk skalabilitas multi-bahasa, siapkan konstanta error di `failures.dart` atau file konfigurasi string.  
   *Tindak Lanjut:* Dicatat sebagai saran perbaikan untuk paruh semester kedua.

---

## 4. Penilaian Kesiapan Proyek Tengah Semester (Praktikum 3)

| Kriteria Evaluasi | Target Standar | Status Proyek | Bukti Verifikasi |
|---|---|:---:|---|
| **Struktur Feature-First** | Pemisahan `domain/`, `data/`, `presentation/` per fitur | **Lolos** | Modul `auth` dan `announcements` terisolasi penuh. |
| **Presentation Steril** | 0 akses SQLite/Dio/Storage mentah di UI | **Lolos** | Grep regex nol temuan di `lib/features/*/presentation`. |
| **Domain Steril** | 0 import Flutter/Dio/SQLite/Firebase di Domain | **Lolos** | Grep regex nol temuan di `lib/features/*/domain` & `lib/core`. |
| **Static Analysis** | `flutter analyze` / `dart analyze` bersih | **Lolos** | `0 errors, 0 warnings` (No issues found). |
| **Code Formatting** | `dart format` mematuhi standar Dart | **Lolos** | 100% file di `lib` dan `test` terformat rapi. |
| **Unit Testing** | Test use case murni dengan fake repository | **Lolos** | 16 test lulus (sukses, validasi, parsing rute, formatting tanggal). |
| **CI Automation** | Penolakan otomatis via GitHub Actions | **Lolos** | File `.github/workflows/ci.yml` aktif memverifikasi format, analyze, dan test. |
| **Dokumentasi & Git Hygiene** | PR template, review checklist, commit konvensional | **Lolos** | Tersedia di `docs/` dan dirangkum pada `REDMI.md`. |
