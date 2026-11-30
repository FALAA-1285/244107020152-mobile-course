/// Menyamarkan data pribadi sebelum teks dikirim ke layanan AI pihak ketiga.
///
/// Yang disamarkan: email, NIK (16 digit), NIM (10–12 digit), dan nomor
/// telepon Indonesia (08xx / +62 / 62). Urutan penting: angka panjang (NIK)
/// diproses sebelum nomor telepon agar tidak tertangkap sebagian.
class Redactor {
  const Redactor();

  static final _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+');
  static final _nik = RegExp(r'\b\d{16}\b');
  static final _phone = RegExp(
    r'(?:\+62|62|0)8\d{1,3}[\s-]?\d{3,4}[\s-]?\d{3,5}',
  );
  static final _nim = RegExp(r'\b\d{10,12}\b');

  String redact(String input) => input
      .replaceAll(_email, '[EMAIL]')
      .replaceAll(_nik, '[NIK]')
      .replaceAll(_phone, '[TELEPON]')
      .replaceAll(_nim, '[NIM]');

  bool containsSensitive(String input) => redact(input) != input;
}
