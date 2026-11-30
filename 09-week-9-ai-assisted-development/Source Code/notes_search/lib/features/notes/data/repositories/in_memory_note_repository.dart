import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';

/// Repository in-memory: dipakai di web/desktop dan sebagai data awal demo.
class InMemoryNoteRepository implements NoteRepository {
  InMemoryNoteRepository([List<Note>? seed]) : _notes = seed ?? seedNotes;

  final List<Note> _notes;

  @override
  Future<List<Note>> fetchNotes() async => List.unmodifiable(_notes);
}

/// Data contoh yang sama dengan isi awal database SQLite.
final seedNotes = <Note>[
  Note(
    id: 1,
    title: 'Belanja bulanan',
    body: 'Beras, telur, minyak',
    updatedAt: DateTime(2026, 11, 20, 8),
  ),
  Note(
    id: 2,
    title: 'Tugas Pemrograman Mobile',
    body: 'Codelab minggu 9: AI-assisted development',
    updatedAt: DateTime(2026, 11, 22, 19),
  ),
  Note(
    id: 3,
    title: 'Daftar BELANJA kos',
    body: 'Sabun, sikat gigi',
    updatedAt: DateTime(2026, 11, 18, 10),
  ),
  Note(
    id: 4,
    title: 'Jadwal UTS',
    body: 'Senin: Basis Data, Rabu: Mobile',
    updatedAt: DateTime(2026, 11, 15, 7),
  ),
  Note(
    id: 5,
    title: 'Ide project akhir',
    body: 'Aplikasi pengumuman kampus offline-first',
    updatedAt: DateTime(2026, 11, 24, 21),
  ),
];
