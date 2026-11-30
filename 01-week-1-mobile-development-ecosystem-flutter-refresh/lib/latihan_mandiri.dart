// Latihan mandiri Dart (minggu 1) – dijalankan di konsol:
//   dart run lib/latihan_mandiri.dart
// print dipakai karena ini latihan konsol, bukan kode aplikasi.
// ignore_for_file: avoid_print

void main() {
  String nama = 'Alya';
  int semester = 3;
  final bool aktif = true;
  print(sapa(nama, semester));
  final mahasiswa = Mahasiswa(nama: nama, aktif: aktif);
  print(mahasiswa.status());

  // 1. Fungsi hitungLuasPersegiPanjang (parameter double).
  print('Luas persegi panjang 4 x 7 = ${hitungLuasPersegiPanjang(4, 7)}');

  // 2-3. Class Profil; email boleh kosong dan ditangani dengan aman.
  final profil = Profil(nama: 'Ahmad Falahi', nim: '244107020152');
  print(profil.ringkasan());

  final profilLengkap = Profil(
    nama: 'Ahmad Falahi',
    nim: '244107020152',
    email: 'ahmad@example.com',
  );
  print(profilLengkap.ringkasan());
}

String sapa(String nama, int semester) => 'Halo $nama, semester $semester';

class Mahasiswa {
  Mahasiswa({required this.nama, required this.aktif});
  final String nama;
  final bool aktif;
  String status() => aktif ? '$nama aktif' : '$nama tidak aktif';
}

/// Menghitung luas persegi panjang.
double hitungLuasPersegiPanjang(double panjang, double lebar) {
  return panjang * lebar;
}

/// Profil mahasiswa: nama dan NIM wajib, email boleh kosong (nullable).
class Profil {
  Profil({required this.nama, required this.nim, this.email});

  final String nama;
  final String nim;
  final String? email;

  /// Email kosong ditangani dengan `??` sehingga tidak perlu operator `!`.
  String ringkasan() =>
      'Nama: $nama, NIM: $nim, Email: ${email ?? 'Tidak ada email'}';
}
