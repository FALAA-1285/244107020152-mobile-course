import 'package:week5_offline_notes/data/local/note.dart';
import 'package:week5_offline_notes/data/repositories/note_repository.dart';

/// Repository palsu tanpa database sungguhan.
class FakeNoteRepository extends NoteRepository {
  FakeNoteRepository({List<Note> items = const [], this.throwError = false})
    : items = [...items],
      super(openDb: () => throw UnimplementedError('tidak memakai SQLite'));

  final List<Note> items;
  final bool throwError;

  @override
  Future<List<Note>> fetchNotes() async {
    if (throwError) throw Exception('db locked (simulasi)');
    return [...items]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  Future<Note?> getNote(int id) async {
    for (final note in items) {
      if (note.id == id) return note;
    }
    return null;
  }

  @override
  Future<void> deleteNote(int id) async => items.removeWhere((n) => n.id == id);

  @override
  Future<int> countDirty() async => items.where((n) => n.dirty).length;

  @override
  Future<void> markAllSynced() async {
    for (var i = 0; i < items.length; i++) {
      final n = items[i];
      items[i] = Note(
        id: n.id,
        title: n.title,
        body: n.body,
        updatedAt: n.updatedAt,
      );
    }
  }
}
