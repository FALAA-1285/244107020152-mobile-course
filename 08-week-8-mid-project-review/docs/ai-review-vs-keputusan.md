# Dokumentasi AI Code Review vs Keputusan Final

Dokumen ini mencatat evaluasi teknis, verifikasi arsitektur, dan perbandingan usulan AI coding assistant dengan keputusan final mahasiswa pada proyek **campus_notify** (Minggu 8).

---

## 1. AI Reviewer Prompt

Prompt terstruktur yang diajukan ke AI coding assistant sesuai instruksi silabus:

```text
Review PR Flutter ini sebagai senior Flutter dev.
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod, GoRouter, SQLite + Dio.
Fokus: kebenaran, arsitektur, dan test. Abaikan style.
Berikan 5 temuan teratas + level (blocker/saran)
+ alasan + usulan potongan kode perbaikan.
```

---

## 2. Lima Temuan Awal dari AI Reviewer

### Temuan 1: Input Validation Trimming pada Domain Use Case
- **Level:** Blocker
- **Alasan AI:** Parameter ID pada `GetAnnouncementDetail` hanya mengecek `id.isEmpty`. String berupa spasi (`"   "`) akan lolos ke repository dan memicu query yang tidak valid.
- **Usulan Kode AI:**
  ```dart
  if (id.trim().isEmpty) {
    return Future.value((
      announcement: null,
      failure: const LocalFailure('ID pengumuman tidak boleh kosong'),
    ));
  }
  ```

### Temuan 2: Edge-Case Test Coverage Kurang Lengkap
- **Level:** Blocker
- **Alasan AI:** Pengujian unit hanya menguji pemanggilan sukses (`id == '1'` dan `id == '3'`). Skenario validasi saat parameter ID berupa string kosong/spasi belum diuji, sehingga rawan regresi.
- **Usulan Kode AI:**
  ```dart
  test('GetAnnouncementDetail usecase mengembalikan failure saat id kosong atau spasi', () async {
    final result = await getAnnouncementDetail.call('   ');
    expect(result.failure, isA<LocalFailure>());
    expect(result.failure?.message, 'ID pengumuman tidak boleh kosong');
    expect(result.announcement, isNull);
  });
  ```

### Temuan 3: Mengganti Dart Record dengan Package `fpdart` (`Either<Failure, T>`)
- **Level:** Saran
- **Alasan AI:** Mengganti tipe kembalian record Dart `({T? data, Failure? failure})` dengan tipe fungsional `Either<Failure, T>` dari package pihak ketiga agar lebih konvensional di industri.
- **Usulan Kode AI:**
  ```dart
  import 'package:fpdart/fpdart.dart';
  Future<Either<Failure, Announcement?>> call(String id);
  ```

### Temuan 4: Penanganan Uncaught Failure di Presentation Provider
- **Level:** Saran
- **Alasan AI:** Pada provider presentation, melempar `Exception(message)` membungkus string pesan ke exception generik. AI mengusulkan melempar pesan string langsung agar UI lebih bersih.
- **Usulan Kode AI:**
  ```dart
  final detail = await ref.watch(getAnnouncementDetailProvider).call(id);
  if (detail.failure != null) throw detail.failure!.message;
  return detail.announcement;
  ```

### Temuan 5: Pindahkan Validasi Input ke Layer Data Model
- **Level:** Blocker
- **Alasan AI:** AI menyarankan agar validasi string ID dipindahkan ke Data Model (`AnnouncementModel.fromMap()`) agar use case tetap tipis (*thin pass-through*).
- **Usulan Kode AI:**
  ```dart
  // Di data/models/announcement_model.dart
  if ((map['id'] as String?)?.trim().isEmpty ?? true) {
    throw FormatException('Invalid ID');
  }
  ```

---

## 3. Checklist Verifikasi & Tabel Keputusan Final (Mahasiswa)

| No | Temuan AI | Level | Status | Bukti Pengujian & Alasan Teknis |
|:---:|---|:---:|:---:|---|
| **1** | Trimming validasi `id.trim().isEmpty` di use case | Blocker | **DITERIMA** | **Bukti:** Pengujian manual membuktikan input `"   "` menghasilkan query error jika dikirim ke repository. Validasi di use case menjamin aturan bisnis terlindungi di gerbang domain. |
| **2** | Menambah unit test untuk edge case parameter kosong/spasi | Blocker | **DITERIMA** | **Bukti:** Test ditambahkan ke `test/announcements_usecase_test.dart` dan berhasil lulus via `flutter test` (16/16 passed). |
| **3** | Migrasi Dart Record ke package `fpdart` | Saran | **DITOLAK** | **Alasan:** Dart 3 sudah memiliki fitur *Records* bawaan secara native, type-safe, dan murni tanpa dependensi eksternal (*zero extra dependencies*). Menambah package baru melanggar prinsip kesederhanaan codelab. |
| **4** | Pemetaan pesan failure ramah pengguna di provider | Saran | **DITERIMA** | **Bukti:** Memastikan UI menampilkan string pesan kegagalan yang ramah tanpa stacktrace mentah. |
| **5** | Memindahkan validasi ke Data Model | Blocker | **DITOLAK KERAS** | **Alasan:** **Melanggar Clean Architecture Dependency Rule!** Validasi aturan bisnis adalah tanggung jawab *Domain Layer* (*Use Case*), bukan *Data Layer*. Memindahkan validasi ke Model akan membocorkan logika bisnis ke lapisan infrastruktur data dan merusak independensi domain. |

---

## 4. Kesimpulan Hasil Evaluasi
1. **3 Temuan Diterima:** Trimming input validation di use case, penambahan unit test untuk edge case, dan unwrap error message ramah pengguna.
2. **2 Temuan Ditolak:**
   - Penolakan package `fpdart` mempertahankan kesederhanaan kode murni Dart tanpa dependensi eksternal.
   - Penolakan pemindahan validasi ke Data Model mempertahankan kemurnian aturan arsitektur Clean Architecture (*Separation of Concerns*).
