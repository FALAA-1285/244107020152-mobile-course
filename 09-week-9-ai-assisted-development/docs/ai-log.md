# AI Log – Minggu 9 (AI-assisted Development)

Fitur: **pencarian judul catatan + empty state** pada aplikasi catatan (lanjutan `week5_offline_notes`).
Project: `Source Code/notes_search`.

---

## 1. Prompt inti (formula 5 slot)

```text
[Peran]   Kamu adalah senior Flutter developer.
[Konteks] Project catatan offline (lanjutan week5_offline_notes), arsitektur
          feature-first: presentation -> domain <- data. State: flutter_riverpod 3.4.3.
          Data: sqflite 2.4.x (Android/iOS), repository in-memory untuk web/desktop/test.
          Entity Note {id, title, body, updatedAt} ada di domain/entities/note.dart.
[Tugas]   Tambahkan pencarian judul catatan + empty state saat query tidak cocok.
[Batas]   Jangan ubah arsitektur. Domain bebas Flutter/Dio/SQLite. Widget tidak boleh
          memanggil SQLite. Logika filter wajib di use case murni. Maks. 80 baris per file.
[Output]  Kode per file + 3 test case (cocok, tak cocok, case-insensitive) + cara uji manual.
```

Konteks yang ditempel: struktur folder `lib/features/notes/**`, isi `note.dart`,
kontrak `note_repository.dart`, dan potongan `pubspec.yaml` (versi `flutter_riverpod`,
`sqflite`). Tidak ada token/secret yang ditempel.

## 2. Output awal AI (ringkas)

| File | Isi usulan AI |
|---|---|
| `domain/usecases/filter_notes.dart` | Fungsi murni `filterNotes(notes, query)`: `trim()` + `toLowerCase()` lalu `contains` pada judul |
| `domain/usecases/get_notes.dart` | Use case `GetNotes` mengurutkan dari `updatedAt` terbaru |
| `presentation/providers/notes_providers.dart` | `noteRepositoryProvider` memilih `SqfliteNoteRepository` / `InMemoryNoteRepository` berdasar platform, `searchQueryProvider` (Notifier), `filteredNotesProvider` |
| `presentation/widgets/*` | `NoteSearchField`, `EmptySearchView`, `NoteTile` |
| `screenshot_test/screenshot_helper.dart` | Helper render screenshot (golden) dengan font Roboto dari SDK |
| `test/search_filter_test.dart`, `test/notes_page_test.dart` | Test filter + widget test empty state |

## 3. Verifikasi 6 langkah

| # | Langkah | Hasil |
|---|---|---|
| 1 | Baca tiap baris | Ditandai: `ref.listen` di `NoteSearchField` (untuk sinkronisasi tombol "Hapus pencarian" ke `TextEditingController`) – dipahami setelah dibaca ulang |
| 2 | Cek import `domain/` | `grep -rnE "^import" lib/features/notes/domain` → hanya import antar file domain. **Lolos** |
| 3 | Cek method ada | `whenData`, `overrideWithValue`, `Notifier` dicek lewat autocomplete IDE di Riverpod 3.4.3. **Lolos** |
| 4 | `flutter analyze` | Percobaan pertama: **1 issue** `unnecessary_import` (`package:flutter/rendering.dart` di helper screenshot). Diperbaiki → `No issues found!` |
| 5 | Test sukses + gagal | 7 unit test + 3 widget test, termasuk query tak cocok → **All tests passed** |
| 6 | Uji manual 3 query | Query kosong, `belanja`, `zzz-tak-ada` → lihat `screenshots/01-03` |

## 4. AI Prompt Challenge – AI sebagai reviewer

Prompt:

```text
Review kode search berikut sebagai senior Flutter dev. Konteks: feature-first
(presentation -> domain <- data), Riverpod 3, SQLite + in-memory. Fokus pada kebenaran,
arsitektur, dan test; abaikan style. Beri tepat 3 temuan, masing-masing dengan level
(blocker/saran) dan alasan.
[tempel: notes_providers.dart, filter_notes.dart, notes_page.dart]
```

Temuan AI dan keputusan:

| # | Temuan AI | Level | Keputusan | Bukti / alasan teknis |
|---|---|---|---|---|
| 1 | `notes_providers.dart` (presentation) meng-import `data/repositories/sqflite_note_repository.dart` dan `in_memory_note_repository.dart` → melanggar dependency rule | Blocker | **Diterima + refactor** | `grep -rnE "import .*(data/\|sqflite)" lib/features/notes/presentation` mengembalikan 2 baris (lihat di bawah). Setelah refactor: provider melempar `UnimplementedError` dan implementasi dipasang di `main.dart` (composition root) lewat `overrideWithValue`. Grep ulang → kosong |
| 2 | Pencarian sebaiknya juga mencocokkan isi (`body`) catatan | Saran | **Ditolak** | Requirement codelab: pencarian *judul*. Mencari body mengubah perilaku yang sudah diuji. Perilaku dikunci dengan test `hanya mencari judul, bukan isi catatan` |
| 3 | Tambahkan debounce 300 ms pada `onChanged` | Saran | **Ditolak (untuk sekarang)** | Filter berjalan di memori atas list kecil (O(n)), bukan query ke DB/API. Debounce menambah latensi ketik dan timer yang mempersulit widget test. Akan dipertimbangkan bila pencarian dipindah ke query SQLite/API |

Bukti temuan #1 (sebelum refactor):

```text
$ grep -rnE "import .*(data/|sqflite)" lib/features/notes/presentation
lib/features/notes/presentation/providers/notes_providers.dart:4:import '../../data/repositories/in_memory_note_repository.dart';
lib/features/notes/presentation/providers/notes_providers.dart:5:import '../../data/repositories/sqflite_note_repository.dart';
```

Sesudah refactor:

```text
$ grep -rnE "import .*(data/|sqflite)" lib/features/notes/presentation
(tidak ada)
```

## 5. Keputusan per file

| File | Keputusan |
|---|---|
| `domain/usecases/filter_notes.dart` | Terima |
| `domain/usecases/get_notes.dart` | Terima |
| `presentation/providers/notes_providers.dart` | Terima + refactor (DI dipindah ke `main.dart`) |
| `presentation/widgets/note_search_field.dart` | Terima |
| `presentation/widgets/empty_search_view.dart` | Terima |
| `screenshot_test/screenshot_helper.dart` | Terima + perbaiki (hapus import tidak perlu) |
| `main.dart` | Tulis ulang manual sebagai composition root |

## 6. Bukti akhir

```text
$ dart format lib test screenshot_test
Formatted 16 files (0 changed) in 0.03 seconds.

$ flutter analyze
Analyzing notes_search...
No issues found! (ran in 7.7s)

$ flutter test
00:00 +10: All tests passed!
```
