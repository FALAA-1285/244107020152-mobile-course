/// Entity catatan pada layer domain.
///
/// Domain tidak boleh bergantung pada Flutter, Dio, maupun SQLite,
/// sehingga entity hanya berisi data murni Dart.
class Note {
  const Note({
    required this.id,
    required this.title,
    this.body = '',
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String body;
  final DateTime updatedAt;
}
