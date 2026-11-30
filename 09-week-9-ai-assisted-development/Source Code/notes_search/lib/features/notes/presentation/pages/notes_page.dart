import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notes_providers.dart';
import '../widgets/empty_search_view.dart';
import '../widgets/note_search_field.dart';
import '../widgets/note_tile.dart';

/// Widget hanya menampilkan state; filter dikerjakan oleh use case domain.
class NotesPage extends ConsumerWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(filteredNotesProvider);
    final query = ref.watch(searchQueryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Catatan')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: NoteSearchField(),
          ),
          Expanded(
            child: results.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Gagal memuat: $error')),
              data: (notes) {
                if (notes.isEmpty && query.trim().isNotEmpty) {
                  return EmptySearchView(
                    query: query,
                    onClear: ref.read(searchQueryProvider.notifier).clear,
                  );
                }
                if (notes.isEmpty) {
                  return const Center(child: Text('Belum ada catatan.'));
                }
                return ListView.builder(
                  itemCount: notes.length,
                  itemBuilder: (context, index) => NoteTile(note: notes[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
