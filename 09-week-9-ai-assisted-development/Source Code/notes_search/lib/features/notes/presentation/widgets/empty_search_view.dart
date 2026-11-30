import 'package:flutter/material.dart';

/// Empty state saat query tidak menemukan catatan.
class EmptySearchView extends StatelessWidget {
  const EmptySearchView({
    super.key,
    required this.query,
    required this.onClear,
  });

  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('empty-search-view'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text('Catatan tidak ditemukan', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Tidak ada judul yang cocok dengan "${query.trim()}".',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.clear),
              label: const Text('Hapus pencarian'),
            ),
          ],
        ),
      ),
    );
  }
}
