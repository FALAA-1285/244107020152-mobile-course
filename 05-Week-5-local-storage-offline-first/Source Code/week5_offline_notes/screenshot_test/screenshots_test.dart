import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:week5_offline_notes/data/local/note.dart';
import 'package:week5_offline_notes/main.dart';
import 'package:week5_offline_notes/pages/notes_page.dart';

import '../test/fake_note_repository.dart';
import 'screenshot_helper.dart';

Future<void> _open(WidgetTester tester) async {
  usePhoneSize(tester);
  // Folder screenshot_test bukan test/, jadi analyzer perlu diberi tahu.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  final repo = FakeNoteRepository(
    items: [
      Note(
        id: 1,
        title: 'Belanja bulanan',
        body: 'Beras, telur, minyak',
        updatedAt: DateTime(2026, 10, 4, 9),
        dirty: true,
      ),
      Note(
        id: 2,
        title: 'Tugas minggu 5',
        body: 'Offline-first dengan sqflite',
        updatedAt: DateTime(2026, 10, 3, 20),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [noteRepositoryProvider.overrideWithValue(repo)],
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('refactor note tile', (tester) async {
    await _open(tester);
    await capture(tester, 'refactor-01-note-tile-badge.png');
  });

  testWidgets('refactor detail', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Belanja bulanan'));
    await tester.pumpAndSettle();
    await capture(tester, 'refactor-02-detail-note-gorouter.png');
  });
}
