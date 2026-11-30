import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/notes/data/repositories/in_memory_note_repository.dart';
import 'features/notes/data/repositories/sqflite_note_repository.dart';
import 'features/notes/domain/repositories/note_repository.dart';
import 'features/notes/presentation/pages/notes_page.dart';
import 'features/notes/presentation/providers/notes_providers.dart';

/// Composition root: memilih implementasi repository sesuai platform.
/// SQLite hanya tersedia di Android/iOS; platform lain memakai in-memory.
NoteRepository createNoteRepository() {
  final mobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  return mobile ? SqfliteNoteRepository() : InMemoryNoteRepository();
}

void main() {
  runApp(
    ProviderScope(
      overrides: [
        noteRepositoryProvider.overrideWithValue(createNoteRepository()),
      ],
      child: const NotesSearchApp(),
    ),
  );
}

class NotesSearchApp extends StatelessWidget {
  const NotesSearchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notes Search',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple),
      home: const NotesPage(),
    );
  }
}
