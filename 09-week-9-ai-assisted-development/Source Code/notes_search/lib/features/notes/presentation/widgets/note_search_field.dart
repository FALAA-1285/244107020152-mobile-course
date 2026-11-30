import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notes_providers.dart';

/// Field pencarian. Controller dimiliki widget ini; perubahan query dari luar
/// (misalnya tombol "Hapus pencarian" di empty state) disinkronkan lewat
/// ref.listen agar teks pada field ikut kosong.
class NoteSearchField extends ConsumerStatefulWidget {
  const NoteSearchField({super.key});

  @override
  ConsumerState<NoteSearchField> createState() => _NoteSearchFieldState();
}

class _NoteSearchFieldState extends ConsumerState<NoteSearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchQueryProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(searchQueryProvider, (_, next) {
      if (next != _controller.text) _controller.text = next;
    });
    return TextField(
      key: const Key('search-field'),
      controller: _controller,
      onChanged: ref.read(searchQueryProvider.notifier).update,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari judul catatan...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(Icons.clear),
                  onPressed: ref.read(searchQueryProvider.notifier).clear,
                ),
        ),
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
