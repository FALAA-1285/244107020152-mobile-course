import '../entities/note.dart';

/// Kontrak sumber data catatan. Implementasinya ada di layer data
/// (SQLite di Android/iOS, in-memory di web/desktop/test).
abstract interface class NoteRepository {
  Future<List<Note>> fetchNotes();
}
