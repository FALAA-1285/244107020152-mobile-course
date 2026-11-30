import 'package:flutter/material.dart';

import '../../domain/entities/note.dart';

class NoteTile extends StatelessWidget {
  const NoteTile({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final initial = note.title.isEmpty ? '?' : note.title[0].toUpperCase();
    return ListTile(
      leading: CircleAvatar(child: Text(initial)),
      title: Text(note.title),
      subtitle: Text(note.body, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
