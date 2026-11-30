# Mobile Development Ecosystem & Flutter Refresh
Tujuan pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. menjelaskan evolusi pengembangan mobile serta perbedaan native, hybrid, dan cross-platform;
2. menjelaskan arsitektur Flutter, peran Dart, struktur proyek, dan widget tree;
3. mengulang dasar Dart: variabel, tipe data, fungsi, class, dan null safety;
4. menyiapkan Flutter, Android SDK, emulator atau perangkat fisik, lalu menjalankan aplikasi pertama;
5. mengubah UI awal Flutter dan menyimpan hasilnya pada repository Git pribadi.

---
### Konsep

#### Native, hybrid, dan cross-platform
| Pendekatan | Cara kerja | Contoh | Kapan dipilih |
|---|---|---|---|
| Native | Satu codebase per platform (Kotlin/Swift) | Aplikasi bawaan OS | Butuh akses API platform terbaru / performa maksimal |
| Hybrid | Web (HTML/JS) di dalam WebView | Cordova, Ionic | Aplikasi konten sederhana berbasis web |
| Cross-platform | Satu codebase, dirender oleh engine sendiri | **Flutter**, React Native | Satu tim untuk Android + iOS dengan UI konsisten |

#### Struktur proyek Flutter
| Folder/File | Isi |
|---|---|
| `lib/` | Kode Dart aplikasi, titik awal `lib/main.dart` |
| `test/` | Unit & widget test |
| `android/`, `ios/`, `web/`, ... | Proyek native per platform |
| `pubspec.yaml` | Nama paket, versi, dependensi, aset |

#### Hot reload vs hot restart
| | Hot reload (`r`) | Hot restart (`R`) |
|---|---|---|
| Yang dimuat ulang | Kode yang berubah, `build()` dijalankan ulang | Seluruh aplikasi dari `main()` |
| State | **Dipertahankan** | **Direset** |
| Cocok untuk | Mengubah tampilan/teks | Mengubah `main()`, variabel global, inisialisasi |

---
### Praktikum 1: Instalasi dan Verifikasi
```bash
git --version
flutter --version
flutter doctor
flutter doctor --android-licenses
flutter devices
```
![flutter doctor](<screenshots/flutter doctor.png>)
![flutter doctor dan devices](screenshots/hasil_flutter_doctor_dan_devices.png)

`flutter doctor` tidak menemukan masalah (*No issues found!*), lisensi Android sudah diterima, dan `flutter devices` mendeteksi 3 target (Windows desktop, Chrome, Edge).

#### Kendala setup yang ditemui
1. **Lokasi `cmdline-tools` Android SDK tidak konsisten.** Saat `flutter doctor --android-licenses`, muncul peringatan bahwa paket `cmdline-tools;8.0` berada di folder `8.0_latest` dan `cmdline-tools;latest` di folder `latest_lama`, serta *"SDK XML file of version 4 was encountered"*. Penyebabnya adalah sisa instalasi command-line tools lama dari Android Studio. Lisensi tetap berhasil diterima (*All SDK package licenses accepted*), sehingga tidak menghambat build; folder lama sebaiknya dirapikan lewat SDK Manager agar peringatan hilang.
2. **Tidak ada target Android saat verifikasi.** `flutter devices` hanya menampilkan Windows, Chrome, dan Edge karena belum ada emulator yang dibuat/dijalankan dan HP belum tersambung. Aplikasi minggu ini dijalankan di Windows desktop; untuk minggu berikutnya dipakai perangkat Android fisik dengan USB debugging.

---
### Praktikum 2: Latihan Mandiri Dart
File: [`lib/latihan_mandiri.dart`](lib/latihan_mandiri.dart) (dijalankan dengan `dart run lib/latihan_mandiri.dart`).
1. Fungsi `hitungLuasPersegiPanjang(double panjang, double lebar)`.
2. Class `Profil` dengan `nama` dan `nim` wajib, serta `email` bertipe `String?` (boleh kosong).
3. Dipanggil dari `main()`; email kosong ditangani dengan `email ?? 'Tidak ada email'` tanpa operator `!`.

```dart
class Profil {
  Profil({required this.nama, required this.nim, this.email});

  final String nama;
  final String nim;
  final String? email;

  String ringkasan() =>
      'Nama: $nama, NIM: $nim, Email: ${email ?? 'Tidak ada email'}';
}
```

#### Hasil Run
![Kode latihan mandiri](<screenshots/Hasil Kode Latihan Mandiri Dart Refresh.png>)
![Hasil run latihan mandiri](<screenshots/Hasil run latihan mandiri Dart Refresh.png>)

> Screenshot di atas diambil sebelum perbaikan (NIM masih tertulis `2441020152`). Output terbaru:
```text
PS ...\01-week-1-mobile-development-ecosystem-flutter-refresh> dart run lib/latihan_mandiri.dart
Halo Alya, semester 3
Alya aktif
Luas persegi panjang 4 x 7 = 28.0
Nama: Ahmad Falahi, NIM: 244107020152, Email: Tidak ada email
Nama: Ahmad Falahi, NIM: 244107020152, Email: ahmad@example.com
```

---
### Praktikum 3: Membuat dan Menjalankan Proyek
```bash
flutter create my_first_app
cd my_first_app
flutter run
```
UI default diganti menjadi halaman **Profil Mahasiswa** (`lib/main.dart`): `Scaffold`, `AppBar` "Profil Mahasiswa", `Icon(Icons.school)`, nama, **NIM**, keterangan minggu kuliah, dan satu informasi tambahan (jurusan & kampus).

#### Hot reload vs hot restart
| Hot reload | Hot restart |
|---|---|
| ![hot reload](<screenshots/hot reload.png>) | ![hot restart](<screenshots/hot restart.png>) |

Berdasarkan log terminal: hot reload ±115 ms (state dipertahankan), hot restart ±294 ms (aplikasi dimuat ulang dari `main()`).

---
### Mini Assignment
1. Aplikasi Profil Mahasiswa berdasarkan praktikum. ✔
2. NIM dan satu informasi tambahan (jurusan & kampus) dengan widget dasar. ✔
3. Push ke repository portfolio sesuai struktur. ✔
4. Screenshot dan penjelasan satu kendala setup. ✔ (lihat Praktikum 1)

#### Hasil Testing
![test mini assignment](<screenshots/test mini assignment.png>)

```text
PS ...\01-week-1-mobile-development-ecosystem-flutter-refresh> flutter analyze
Analyzing 01-week-1-mobile-development-ecosystem-flutter-refresh...
No issues found! (ran in 2.3s)

PS ...\01-week-1-mobile-development-ecosystem-flutter-refresh> flutter test
00:00 +3: All tests passed!
```
Test: tampilan Profil Mahasiswa (nama & NIM), `hitungLuasPersegiPanjang`, dan `Profil` tanpa email.

#### Cara Menjalankan
```bash
cd 01-week-1-mobile-development-ecosystem-flutter-refresh
flutter pub get
flutter run                          # aplikasi Profil Mahasiswa
dart run lib/latihan_mandiri.dart    # latihan mandiri Dart
flutter test
```

#### Stack Teknologi
Dart, Flutter (channel stable), VS Code, Git, Flutter CLI. Target uji: Windows desktop dan web (Chrome/Edge).

Laporan versi dokumen juga tersedia di [`docs/Laporan Praktikum.docx`](<docs/Laporan Praktikum.docx>).

---
### Refleksi
**1. Kapan native lebih tepat dipilih daripada cross-platform?**
Saat aplikasi sangat bergantung pada fitur platform yang baru atau spesifik (misalnya integrasi mendalam dengan sensor, widget sistem, AR, atau API terbaru Android/iOS yang belum ada plugin Flutter-nya), membutuhkan performa maksimal seperti game 3D atau pemrosesan video real-time, atau timnya memang sudah terspesialisasi per platform. Untuk aplikasi bisnis umum seperti aplikasi kampus, cross-platform lebih efisien.

**2. Bagaimana perubahan state berhubungan dengan widget tree dan UI deklaratif?**
Di Flutter, UI adalah fungsi dari state. Ketika state berubah (misalnya lewat `setState`), Flutter memanggil ulang `build()` bagian widget tree yang terdampak lalu membandingkan hasilnya dengan tree sebelumnya, sehingga hanya bagian yang berubah yang digambar ulang. Kita cukup mendeskripsikan tampilan untuk state tertentu, bukan mengubah elemen UI satu per satu.

**3. Mengapa commit kecil dengan pesan jelas bermanfaat bagi pekerjaan tim dan portfolio?**
Commit kecil mudah direview, mudah dicari saat menelusuri bug (`git log`, `git bisect`), dan mudah di-*revert* tanpa ikut membatalkan perubahan lain. Pesan yang jelas menjelaskan *apa* dan *mengapa* sebuah perubahan dibuat, sehingga anggota tim maupun perekrut yang melihat portfolio bisa memahami proses kerja kita, bukan hanya hasil akhirnya.
