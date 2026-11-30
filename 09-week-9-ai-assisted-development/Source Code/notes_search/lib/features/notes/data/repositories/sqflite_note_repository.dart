import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import 'in_memory_note_repository.dart';

/// Repository SQLite (lanjutan dari week5_offline_notes).
class SqfliteNoteRepository implements NoteRepository {
  Database? _db;

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'notes_search.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL DEFAULT '',
            updated_at TEXT NOT NULL
          )
        ''');
        final batch = db.batch();
        for (final note in seedNotes) {
          batch.insert('notes', {
            'id': note.id,
            'title': note.title,
            'body': note.body,
            'updated_at': note.updatedAt.toIso8601String(),
          });
        }
        await batch.commit(noResult: true);
      },
    );
    return _db = db;
  }

  @override
  Future<List<Note>> fetchNotes() async {
    final db = await _open();
    final rows = await db.query('notes');
    return rows.map(_fromRow).toList();
  }

  Note _fromRow(Map<String, Object?> row) => Note(
    id: (row['id'] as num?)?.toInt() ?? 0,
    title: row['title'] as String? ?? '',
    body: row['body'] as String? ?? '',
    updatedAt:
        DateTime.tryParse(row['updated_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );
}
