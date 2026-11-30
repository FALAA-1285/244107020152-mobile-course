/// Panjang maksimum judul tugas (setelah spasi awal/akhir dibuang).
const maxTaskTitleLength = 50;

/// Judul valid jika berisi teks setelah spasi awal dan akhir diabaikan,
/// dan panjangnya tidak melebihi [maxTaskTitleLength].
bool isValidTaskTitle(String value) => validateTaskTitle(value) == null;

/// Mengembalikan pesan error untuk ditampilkan di form, atau `null` jika valid.
String? validateTaskTitle(String value) {
  final title = value.trim();
  if (title.isEmpty) return 'Judul tugas tidak boleh kosong';
  if (title.length > maxTaskTitleLength) {
    return 'Judul maksimal $maxTaskTitleLength karakter';
  }
  return null;
}
