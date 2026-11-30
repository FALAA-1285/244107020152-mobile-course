import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/data/local/note.dart';
import 'package:week5_offline_notes/data/sync.dart';
import 'package:week5_offline_notes/pages/notes_page.dart';

import 'fake_note_repository.dart';

void main() {
  test('fromMap aman terhadap field yang hilang', () {
    final note = Note.fromMap({'title': 'Belanja'});
    expect(note.title, 'Belanja');
    expect(note.body, '');
    expect(note.dirty, isFalse);
  });

  test('flag dirty bertahan pada serialisasi', () {
    final note = Note(
      title: 'a',
      updatedAt: DateTime(2026, 9, 18),
      dirty: true,
    );
    final restored = Note.fromMap(note.toMap());
    expect(restored.dirty, isTrue);
  });

  test('provider sukses dengan repository palsu', () async {
    final container = ProviderContainer(
      overrides: [
        noteRepositoryProvider.overrideWithValue(
          FakeNoteRepository(
            items: [Note(id: 1, title: 'Tes', updatedAt: DateTime.now())],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final notes = await container.read(noteListProvider.future);
    expect(notes, hasLength(1));
    expect(notes.first.title, 'Tes');
  });

  test('provider error dengan repository palsu', () async {
    final container = ProviderContainer(
      overrides: [
        noteRepositoryProvider.overrideWithValue(
          FakeNoteRepository(throwError: true),
        ),
      ],
      retry: (retryCount, error) => null, // matikan retry otomatis Riverpod 3
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(noteListProvider.future),
      throwsA(isA<Exception>()),
    );
  });

  test('syncNotes mengirim catatan dirty lalu badge kembali 0', () async {
    final repo = FakeNoteRepository(
      items: [
        Note(id: 1, title: 'A', updatedAt: DateTime.now(), dirty: true),
        Note(id: 2, title: 'B', updatedAt: DateTime.now(), dirty: true),
        Note(id: 3, title: 'C', updatedAt: DateTime.now()),
      ],
    );
    expect(await repo.countDirty(), 2);
    expect(await syncNotes(repo), 2);
    expect(await repo.countDirty(), 0);
  });
}
