import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat_controller.dart';

/// Dialog untuk menyimpan API key ke secure storage.
/// Key yang tersimpan hanya ditampilkan 4 karakter terakhirnya.
class ApiKeyDialog extends ConsumerStatefulWidget {
  const ApiKeyDialog({super.key});

  @override
  ConsumerState<ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends ConsumerState<ApiKeyDialog> {
  final _controller = TextEditingController();
  String? _savedHint;

  @override
  void initState() {
    super.initState();
    ref.read(apiKeyStoreProvider).read().then((key) {
      if (!mounted || key == null || key.length < 4) return;
      setState(() => _savedHint = '••••${key.substring(key.length - 4)}');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.read(apiKeyStoreProvider);
    return AlertDialog(
      title: const Text('API Key Gemini'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _savedHint == null
                ? 'Belum ada API key tersimpan.'
                : 'Key tersimpan: $_savedHint',
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('api-key-field'),
            controller: _controller,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'API key baru',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Disimpan terenkripsi di perangkat (flutter_secure_storage), '
            'tidak di source code.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await store.clear();
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Hapus key'),
        ),
        FilledButton(
          onPressed: () async {
            final key = _controller.text.trim();
            if (key.isEmpty) return;
            await store.save(key);
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
