import 'package:flutter_test/flutter_test.dart';
import 'package:notes_search/features/notes/data/repositories/in_memory_note_repository.dart';
import 'package:notes_search/features/notes/domain/entities/note.dart';
import 'package:notes_search/features/notes/domain/usecases/filter_notes.dart';
import 'package:notes_search/features/notes/domain/usecases/get_notes.dart';

void main() {
  final list = seedNotes;

  group('filterNotes', () {
    test('filter abaikan huruf besar/kecil', () {
      final result = filterNotes(list, 'belanja');
      expect(result.length, 2);
      expect(
        result.map((n) => n.title),
        containsAll(['Belanja bulanan', 'Daftar BELANJA kos']),
      );
    });

    test('query tak cocok kembalikan kosong', () {
      expect(filterNotes(list, 'zzz-tak-ada'), isEmpty);
    });

    test('spasi di awal/akhir query diabaikan', () {
      expect(filterNotes(list, '  uts  ').single.title, 'Jadwal UTS');
    });

    test('query kosong atau hanya spasi mengembalikan semua catatan', () {
      expect(filterNotes(list, ''), hasLength(list.length));
      expect(filterNotes(list, '   '), hasLength(list.length));
    });

    test('hanya mencari judul, bukan isi catatan', () {
      // "Beras" hanya ada di body catatan "Belanja bulanan".
      expect(filterNotes(list, 'beras'), isEmpty);
    });
  });

  group('GetNotes', () {
    test('mengurutkan catatan dari yang terbaru', () async {
      final notes = await GetNotes(InMemoryNoteRepository())();
      expect(notes.first.title, 'Ide project akhir');
      expect(notes.last.title, 'Jadwal UTS');
    });

    test('tidak mengubah urutan list sumber', () async {
      final source = [
        Note(id: 1, title: 'lama', updatedAt: DateTime(2020)),
        Note(id: 2, title: 'baru', updatedAt: DateTime(2026)),
      ];
      await GetNotes(InMemoryNoteRepository(source))();
      expect(source.first.title, 'lama');
    });
  });
}
