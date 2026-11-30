import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/note.dart';
import 'notes_page.dart';

/// Detail catatan dibaca langsung dari repository lokal (SQLite),
/// bukan dari state halaman list.
final noteDetailProvider = FutureProvider.family<Note?, int>((ref, id) {
  return ref.watch(noteRepositoryProvider).getNote(id);
});

class NoteDetailPage extends ConsumerWidget {
  const NoteDetailPage({super.key, required this.noteId});

  /// Null bila id pada URL bukan angka.
  final int? noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = noteId;
    if (id == null) return const _NotFound();

    return ref
        .watch(noteDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Detail Catatan')),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Detail Catatan')),
            body: Center(child: Text('Gagal membaca catatan: $e')),
          ),
          data: (note) {
            if (note == null) return const _NotFound();
            return Scaffold(
              appBar: AppBar(title: Text(note.title)),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    note.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Diperbarui: ${note.updatedAt.toLocal()}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    note.dirty
                        ? 'Status: belum tersinkron'
                        : 'Status: tersinkron',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Divider(height: 24),
                  Text(note.body.isEmpty ? '(tanpa isi)' : note.body),
                ],
              ),
            );
          },
        );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Catatan')),
      body: const Center(child: Text('Catatan tidak ditemukan.')),
    );
  }
}
