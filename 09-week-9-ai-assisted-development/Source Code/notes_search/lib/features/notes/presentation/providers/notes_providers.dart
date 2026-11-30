import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/usecases/filter_notes.dart';
import '../../domain/usecases/get_notes.dart';

/// Presentation hanya mengenal kontrak domain. Implementasi konkret
/// (SQLite / in-memory) dipasang di composition root (`main.dart`) lewat
/// `overrideWithValue`, sehingga layer ini tidak meng-import layer data.
final noteRepositoryProvider = Provider<NoteRepository>(
  (ref) => throw UnimplementedError('noteRepositoryProvider belum di-override'),
);

final notesProvider = FutureProvider<List<Note>>((ref) {
  return GetNotes(ref.watch(noteRepositoryProvider))();
});

/// State query pencarian. Notifier hanya menyimpan state, tanpa logika filter.
final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String query) => state = query;

  void clear() => state = '';
}

/// Hasil pencarian: menggabungkan daftar catatan + query lewat use case murni.
final filteredNotesProvider = Provider<AsyncValue<List<Note>>>((ref) {
  final query = ref.watch(searchQueryProvider);
  return ref
      .watch(notesProvider)
      .whenData((notes) => filterNotes(notes, query));
});
