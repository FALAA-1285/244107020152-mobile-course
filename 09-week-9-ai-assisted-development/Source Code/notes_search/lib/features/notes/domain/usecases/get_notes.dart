import '../entities/note.dart';
import '../repositories/note_repository.dart';

/// Mengambil catatan dan mengurutkan dari yang terbaru.
class GetNotes {
  const GetNotes(this._repository);

  final NoteRepository _repository;

  Future<List<Note>> call() async {
    final notes = await _repository.fetchNotes();
    return [...notes]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }
}
