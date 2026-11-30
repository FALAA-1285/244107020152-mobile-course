import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_search/features/notes/data/repositories/in_memory_note_repository.dart';
import 'package:notes_search/features/notes/presentation/pages/notes_page.dart';
import 'package:notes_search/features/notes/presentation/providers/notes_providers.dart';

Widget _app() => ProviderScope(
  overrides: [
    noteRepositoryProvider.overrideWithValue(InMemoryNoteRepository()),
  ],
  child: const MaterialApp(home: NotesPage()),
);

void main() {
  testWidgets('menampilkan semua catatan saat query kosong', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Belanja bulanan'), findsOneWidget);
    expect(find.text('Jadwal UTS'), findsOneWidget);
    expect(find.byKey(const Key('empty-search-view')), findsNothing);
  });

  testWidgets('query cocok hanya menampilkan catatan yang sesuai', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('search-field')), 'BELANJA');
    await tester.pump();

    expect(find.text('Belanja bulanan'), findsOneWidget);
    expect(find.text('Daftar BELANJA kos'), findsOneWidget);
    expect(find.text('Jadwal UTS'), findsNothing);
  });

  testWidgets('query tak cocok menampilkan empty state lalu bisa dihapus', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('search-field')), 'zzz');
    await tester.pump();

    expect(find.byKey(const Key('empty-search-view')), findsOneWidget);
    expect(find.text('Catatan tidak ditemukan'), findsOneWidget);

    await tester.tap(find.text('Hapus pencarian'));
    await tester.pump();

    expect(find.byKey(const Key('empty-search-view')), findsNothing);
    expect(find.text('Jadwal UTS'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('search-field')),
    );
    expect(field.controller!.text, isEmpty);
  });
}
