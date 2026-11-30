import '../entities/note.dart';

/// Use case murni untuk pencarian judul catatan.
///
/// Aturan:
/// - spasi di awal/akhir query diabaikan;
/// - pencocokan tidak membedakan huruf besar/kecil;
/// - query kosong mengembalikan semua catatan.
List<Note> filterNotes(List<Note> notes, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return notes;
  return notes
      .where((note) => note.title.toLowerCase().contains(normalized))
      .toList(growable: false);
}
