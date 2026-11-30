# AI-assisted Development / Vibe Coding
Tujuan pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. menjelaskan workflow AI-assisted development (prompt, generate, verify, test, refactor, explain);
2. menulis prompt dan konteks yang efektif untuk fitur Flutter kecil;
3. mengenali halusinasi dan keterbatasan AI pada kode Flutter;
4. melakukan debugging dan refactoring kode hasil AI ke Clean Architecture;
5. menguji kode hasil AI dengan `flutter analyze` dan test;
6. mendokumentasikan prompt, hasil AI, keputusan terima/tolak, dan bukti uji di `docs/ai-log.md`.

---
### Konsep AI-assisted Development

#### Siklus generate sampai explain
| Langkah | Isi |
|---|---|
| 1. Prompt | Instruksi + konteks proyek |
| 2. Generate | AI mengusulkan kode |
| 3. Verify | Baca, grep, cek API nyata |
| 4. Test | `flutter analyze` + unit/widget test |
| 5. Refactor | Rapikan ke Clean Architecture |
| 6. Explain | Jelaskan tanpa membuka AI |

Jika langkah 3–6 dilewati, itulah yang disebut *vibe coding*: kode diterima hanya karena "kelihatannya jalan".

#### Yang AI kuasai dan tidak
| Area | Contoh | Sikap |
|---|---|---|
| Kuat | Boilerplate, pola umum, draft test, docs | Manfaatkan, tetap uji |
| Lemah | API baru, versi package, logika bisnis khusus | Verifikasi ekstra |
| Berbahaya | Token auth, query SQL, aturan keamanan | Jangan tempel secret; tulis manual |

#### Tiga pola halusinasi Flutter
- **Method fiktif** – method yang tidak ada di API (cek autocomplete IDE + pub.dev).
- **Package kadaluarsa** – AI memakai API versi lama padahal `pubspec.lock` versi baru (cek CHANGELOG).
- **Logika yakin tapi salah** – misalnya filter *case-sensitive*; dibuktikan dengan satu test kecil.

Prinsip: klaim AI adalah hipotesis sampai ada bukti (hasil grep, `flutter analyze` bersih, test hijau).

#### Formula prompt 5 slot
| Slot | Isi pada praktikum ini |
|---|---|
| Peran | Senior Flutter developer |
| Konteks | Feature-first (presentation → domain ← data), Riverpod 3.4.3, SQLite + in-memory |
| Tugas | Tambah pencarian judul catatan + empty state |
| Batas | Jangan ubah arsitektur, domain bebas Flutter/SQLite, maks. 80 baris per file |
| Output | Kode + 3 test case + cara uji |

---
### Praktikum: Fitur Search Catatan + Empty State
Fitur kecil ditambahkan ke aplikasi catatan (lanjutan `week5_offline_notes`) pada project `Source Code/notes_search`.

#### Struktur Project
```text
lib/
├── main.dart                                   # composition root (pilih repository per platform)
└── features/notes/
    ├── domain/
    │   ├── entities/note.dart
    │   ├── repositories/note_repository.dart   # kontrak abstrak
    │   └── usecases/
    │       ├── filter_notes.dart               # aturan search (murni Dart)
    │       └── get_notes.dart
    ├── data/repositories/
    │   ├── sqflite_note_repository.dart        # Android/iOS
    │   └── in_memory_note_repository.dart      # web/desktop/test
    └── presentation/
        ├── providers/notes_providers.dart      # state saja
        ├── pages/notes_page.dart               # UI saja
        └── widgets/ (note_search_field, empty_search_view, note_tile)
test/
├── search_filter_test.dart
└── notes_page_test.dart
```

Urutan dependensi: **widget (UI) → notifier/provider (state) → use case (aturan filter) → repository (SQLite)**.

#### Aturan Pencarian (use case `filterNotes`)
- spasi di awal/akhir query diabaikan (`trim()`);
- tidak membedakan huruf besar/kecil (`toLowerCase()` pada query dan judul);
- query kosong mengembalikan semua catatan;
- hanya mencari judul.

#### Hasil Run
Query kosong (semua catatan, urut terbaru):

![alt text](screenshots/01-query-kosong.png)

Query `belanja` (cocok dengan "Belanja bulanan" dan "Daftar BELANJA kos"):

![alt text](screenshots/02-query-cocok.png)

Query `zzz-tak-ada` (empty state + tombol hapus pencarian):

![alt text](screenshots/03-query-tak-cocok-empty-state.png)

> Screenshot dirender dari widget aplikasi asli melalui `screenshot_test/screenshots_test.dart` (`flutter test screenshot_test --update-goldens`).

---
### Debugging dan Refactor ke Layer yang Benar
Temuan nyata saat verifikasi: provider pada layer **presentation** meng-import implementasi **data** (SQLite dan in-memory), sehingga melanggar dependency rule Minggu 7.

```text
$ grep -rnE "import .*(data/|sqflite)" lib/features/notes/presentation
lib/features/notes/presentation/providers/notes_providers.dart:4:import '../../data/repositories/in_memory_note_repository.dart';
lib/features/notes/presentation/providers/notes_providers.dart:5:import '../../data/repositories/sqflite_note_repository.dart';
```

Perbaikan:
```dart
// presentation/providers/notes_providers.dart – hanya mengenal kontrak domain
final noteRepositoryProvider = Provider<NoteRepository>(
  (ref) => throw UnimplementedError('noteRepositoryProvider belum di-override'),
);

// main.dart – composition root
void main() {
  runApp(
    ProviderScope(
      overrides: [
        noteRepositoryProvider.overrideWithValue(createNoteRepository()),
      ],
      child: const NotesSearchApp(),
    ),
  );
}
```
Setelah refactor, grep yang sama tidak mengembalikan hasil, `flutter analyze` bersih, dan seluruh test tetap hijau.

---
### AI Challenge
#### 1. Prompt Awal
```text
Review kode search berikut sebagai senior Flutter dev. Konteks: feature-first
(presentation -> domain <- data), Riverpod 3, SQLite + in-memory. Fokus pada kebenaran,
arsitektur, dan test; abaikan style. Beri tepat 3 temuan, masing-masing dengan level
(blocker/saran) dan alasan.
```

#### 2. Output Awal AI
AI memberikan 3 temuan:
1. **[Blocker]** Presentation meng-import repository dari layer data.
2. **[Saran]** Pencarian juga mencocokkan isi (`body`) catatan.
3. **[Saran]** Tambahkan debounce 300 ms pada `onChanged`.

#### 3. Perbaikan yang Dilakukan
| # | Temuan | Keputusan | Bukti / Alasan |
|---|---|---|---|
| 1 | Import lintas layer | **Diterima + refactor** | Dibuktikan dengan grep (2 baris), DI dipindah ke `main.dart`, grep ulang kosong |
| 2 | Cari juga di body | **Ditolak** | Requirement adalah pencarian judul; dikunci dengan test `hanya mencari judul, bukan isi catatan` |
| 3 | Debounce 300 ms | **Ditolak** | Filter berjalan di memori atas list kecil; debounce hanya menambah latensi & kompleksitas test |

Selain itu `flutter analyze` pertama menemukan 1 issue `unnecessary_import` pada helper screenshot hasil AI, lalu diperbaiki.

Log lengkap (prompt 5 slot, konteks, output awal, tabel keputusan per file) ada di [`docs/ai-log.md`](docs/ai-log.md).

#### 4. Hasil Testing
```text
PS ...\09-week-9-ai-assisted-development\Source Code\notes_search> flutter analyze
Analyzing notes_search...
No issues found! (ran in 7.7s)

PS ...\09-week-9-ai-assisted-development\Source Code\notes_search> flutter test
00:00 +0: filterNotes filter abaikan huruf besar/kecil
00:00 +1: filterNotes query tak cocok kembalikan kosong
00:00 +2: filterNotes spasi di awal/akhir query diabaikan
00:00 +3: filterNotes query kosong atau hanya spasi mengembalikan semua catatan
00:00 +4: filterNotes hanya mencari judul, bukan isi catatan
00:00 +5: GetNotes mengurutkan catatan dari yang terbaru
00:00 +6: GetNotes tidak mengubah urutan list sumber
00:00 +7: menampilkan semua catatan saat query kosong
00:02 +8: query cocok hanya menampilkan catatan yang sesuai
00:02 +9: query tak cocok menampilkan empty state lalu bisa dihapus
00:03 +10: All tests passed!
```

#### Verifikasi Implementasi AI (Checklist)
- [x] **Minimal 1 temuan AI terbukti benar lalu diperbaiki** – import lintas layer (bukti grep).
- [x] **Minimal 1 temuan AI ditolak dengan alasan teknis** – pencarian body & debounce.
- [x] **Keputusan tiap file** (terima / terima + refactor / tulis manual) – tabel di `docs/ai-log.md`.
- [x] **Mampu menjelaskan tiap keputusan tanpa membuka AI.**
- [x] **Prompt, output AI, tabel usulan-vs-keputusan, dan bukti analyze + test** tersimpan di `docs/`.

---
### Refactoring Challenge
1. **Perkecil hasil AI menjadi fungsi kecil yang bisa diuji** – tidak ada file di atas 80 baris; empty state, search field, dan tile dipisah menjadi widget sendiri.
2. **Pindahkan filter dari widget ke use case domain murni** – `filterNotes()` di `domain/usecases/filter_notes.dart`, widget hanya membaca `filteredNotesProvider`.
3. **Hapus import lintas layer** – DI repository dipindah ke `main.dart`, `flutter analyze` tetap bersih.

---
### Tugas (Mini Project / Industry Challenge)
1. Menambahkan satu fitur kecil dengan AI (search) + empty state. ✔
2. Prompt inti, konteks, dan output awal AI di `docs/ai-log.md`. ✔
3. Bukti mesin hijau `flutter analyze` + `flutter test` (di atas). ✔
4. Tabel terima/tolak saran AI + alasan teknis + bukti grep/test. ✔
5. Folder `09-week-9-ai-assisted-development/` berisi `docs/`, `REDMI.md`, `screenshots/`, dan `Source Code/`. ✔

#### Cara Menjalankan
```bash
cd "09-week-9-ai-assisted-development/Source Code/notes_search"
flutter pub get
flutter run                                  # Android memakai SQLite, web/desktop memakai in-memory
flutter test                                 # unit + widget test
flutter test screenshot_test --update-goldens   # render ulang screenshot
```

---
### Refleksi
**1. Satu halusinasi/kesalahan AI apa yang Anda temukan dan bagaimana membuktikannya?**
AI menaruh pemilihan repository (SQLite/in-memory) langsung di provider presentation sehingga layer presentation meng-import layer data. Kodenya jalan dan test hijau, jadi kesalahannya tidak terlihat dari hasil run. Saya membuktikannya dengan `grep -rnE "import .*(data/|sqflite)" lib/features/notes/presentation` yang mengembalikan 2 baris, lalu setelah refactor grep yang sama kosong.

**2. Prompt mana yang paling membantu dan apa yang Anda ubah?**
Prompt 5 slot dengan bagian *Batas* yang tegas ("domain bebas Flutter/SQLite, filter wajib di use case murni, maks. 80 baris"). Tanpa batas itu AI cenderung menaruh `where(...)` di dalam `build()`. Saya juga menambahkan versi package (`flutter_riverpod 3.4.3`) agar AI tidak memakai API Riverpod 2.

**3. Satu refactor apa yang Anda lakukan pada kode AI?**
Memindahkan *dependency injection* repository ke composition root (`main.dart`) memakai `overrideWithValue`, sehingga presentation hanya mengenal kontrak `NoteRepository`. Bonusnya, test cukup meng-override provider dengan `InMemoryNoteRepository` tanpa menyentuh SQLite.

**4. Keputusan terima/tolak mana yang paling sulit?**
Menolak debounce. Debounce adalah praktik umum dan terdengar "lebih profesional", tetapi untuk filter in-memory pada list kecil justru menambah latensi ketik dan membuat widget test perlu menunggu timer. Keputusan ini saya catat agar dievaluasi ulang ketika pencarian pindah ke query SQLite atau API.
