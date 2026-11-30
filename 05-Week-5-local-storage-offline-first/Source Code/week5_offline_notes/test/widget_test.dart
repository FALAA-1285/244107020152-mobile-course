import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:week5_offline_notes/data/local/note.dart';
import 'package:week5_offline_notes/main.dart';
import 'package:week5_offline_notes/pages/notes_page.dart';

import 'fake_note_repository.dart';

Future<FakeNoteRepository> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final repo = FakeNoteRepository(
    items: [
      Note(
        id: 1,
        title: 'Belanja',
        body: 'Beras',
        updatedAt: DateTime(2026, 10, 2),
        dirty: true,
      ),
      Note(id: 2, title: 'Jadwal UTS', updatedAt: DateTime(2026, 10, 1)),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [noteRepositoryProvider.overrideWithValue(repo)],
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('daftar catatan menampilkan badge belum tersinkron', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('Belanja'), findsOneWidget);
    expect(find.text('Jadwal UTS'), findsOneWidget);
    // Hanya catatan dirty yang diberi badge, dan AppBar menampilkan jumlahnya.
    expect(find.byKey(const Key('dirty-badge')), findsOneWidget);
    expect(find.text('1 belum sync'), findsOneWidget);
  });

  testWidgets('sync membuat badge dirty kembali 0', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('1 belum sync'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dirty-badge')), findsNothing);
    expect(find.text('1 catatan berhasil disinkron'), findsOneWidget);
  });

  testWidgets('tap catatan membuka detail /note/:id dari repository', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Jadwal UTS'));
    await tester.pumpAndSettle();

    expect(find.text('Status: tersinkron'), findsOneWidget);
    expect(find.text('(tanpa isi)'), findsOneWidget);
  });
}
