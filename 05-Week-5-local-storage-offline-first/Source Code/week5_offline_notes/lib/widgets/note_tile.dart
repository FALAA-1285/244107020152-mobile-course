import 'package:flutter/material.dart';

import '../data/local/note.dart';

/// Satu baris catatan. Catatan dengan `dirty == true` diberi badge
/// "belum tersinkron" agar pengguna tahu perubahan belum terkirim.
class NoteTile extends StatelessWidget {
  const NoteTile({super.key, required this.note, this.onTap, this.onDelete});

  final Note note;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      leading: note.dirty
          ? const Icon(Icons.cloud_off, color: Colors.orange)
          : const Icon(Icons.cloud_done, color: Colors.green),
      title: Text(note.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            note.body.isNotEmpty
                ? note.body
                : 'Diperbarui: ${note.updatedAt.toLocal()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (note.dirty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                key: const Key('dirty-badge'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'belum tersinkron',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: scheme.onTertiaryContainer),
                ),
              ),
            ),
        ],
      ),
      trailing: IconButton(
        tooltip: 'Hapus catatan',
        icon: const Icon(Icons.delete_outline),
        onPressed: onDelete,
      ),
    );
  }
}
