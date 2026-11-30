import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_search/features/notes/data/repositories/in_memory_note_repository.dart';
import 'package:notes_search/features/notes/presentation/providers/notes_providers.dart';
import 'package:notes_search/main.dart';

import 'screenshot_helper.dart';

Future<void> _open(WidgetTester tester) async {
  usePhoneSize(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        noteRepositoryProvider.overrideWithValue(InMemoryNoteRepository()),
      ],
      child: const NotesSearchApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('01 query kosong', (tester) async {
    await _open(tester);
    await capture(tester, '01-query-kosong.png');
  });

  testWidgets('02 query cocok', (tester) async {
    await _open(tester);
    await tester.enterText(find.byKey(const Key('search-field')), 'belanja');
    await capture(tester, '02-query-cocok.png');
  });

  testWidgets('03 query tak cocok', (tester) async {
    await _open(tester);
    await tester.enterText(
      find.byKey(const Key('search-field')),
      'zzz-tak-ada',
    );
    await capture(tester, '03-query-tak-cocok-empty-state.png');
  });
}
