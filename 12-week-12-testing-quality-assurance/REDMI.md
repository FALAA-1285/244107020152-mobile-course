# Pengujian dan Jaminan Kualitas (Testing & Quality Assurance)
Tujuan pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. menentukan bagian aplikasi yang perlu diuji dengan pengujian unit, widget, atau integrasi;
2. menulis pengujian unit untuk logika dan kasus tepi;
3. menguji tampilan dan interaksi widget Flutter;
4. memisahkan dependensi agar kode mudah diuji, termasuk dengan fake repository;
5. menjalankan pengujian integrasi dan memakai cakupan kode sebagai bahan evaluasi.

---
### Konsep

#### Pilih jenis pengujian
| Jenis | Yang diperiksa | Contoh di praktikum |
|---|---|---|
| Unit | Satu fungsi/objek tanpa merender UI | `isValidTaskTitle`, `TaskService` |
| Widget | Tampilan dan interaksi widget | Form menampilkan pesan saat input tidak valid |
| Integrasi | Alur aplikasi dari awal hingga akhir di perangkat | Pengguna menambah tugas dan melihatnya di daftar |

Unit test paling cepat, widget test memeriksa UI tanpa perangkat, integration test paling lengkap tetapi paling lambat.

#### Rancang kode agar mudah diuji
- Widget menangani tampilan, repository menangani sumber data.
- Repository diberikan lewat konstruktor (`TaskService(this._repository)`) sehingga bisa diganti fake.
- Fokus pada perilaku penting: aturan bisnis, validasi, alur utama.

#### Pola Arrange – Act – Assert
```dart
test('nilai batas: tepat 50 karakter diterima', () {
  final title = 'a' * maxTaskTitleLength;   // Arrange
  final valid = isValidTaskTitle(title);    // Act
  expect(valid, isTrue);                    // Assert
});
```

---
### Praktikum
Project: `Source Code/testing_lab`
```text
lib/
├── main.dart                         # TestingLabApp(repository: ...)
├── domain/
│   ├── is_valid_task_title.dart      # aturan validasi (maks. 50 karakter)
│   ├── task_repository.dart          # kontrak sumber data
│   └── task_service.dart
├── data/in_memory_task_repository.dart
└── ui/task_list_page.dart
test/
├── fake_task_repository.dart         # sukses / error / respons ditahan
├── is_valid_task_title_test.dart
├── task_service_test.dart
└── task_list_page_test.dart
integration_test/app_test.dart
```

#### 1. Catat perilaku
17 skenario (sukses, kasus tepi, nilai batas, kegagalan, regresi, alur utama) dicatat di [`docs/test-plan.md`](docs/test-plan.md).

#### 2. Uji logika (unit)
```dart
bool isValidTaskTitle(String value) => validateTaskTitle(value) == null;

String? validateTaskTitle(String value) {
  final title = value.trim();
  if (title.isEmpty) return 'Judul tugas tidak boleh kosong';
  if (title.length > maxTaskTitleLength) return 'Judul maksimal $maxTaskTitleLength karakter';
  return null;
}
```
Diuji: teks valid, kosong, spasi saja, tab/newline, tepat 50 karakter, 51 karakter, spasi awal/akhir.

#### 3. Uji dependensi (fake repository)
```dart
abstract interface class TaskRepository {
  Future<List<String>> getTasks();
  Future<void> addTask(String title);
}

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({List<String> tasks = const [], this.error, this.addError, this.gate});
  ...
}
```
Fake dapat mengembalikan data, melempar error, atau menahan respons (`Completer`) untuk menguji loading. Test `error repository diteruskan, bukan diubah menjadi list kosong` memastikan error tidak "hilang" diam-diam.

#### 4. Uji UI (widget)
Kontrol diberi `Key` (`task-title-field`, `save-task-button`, `retry-button`, `tasks-loading`). Diuji: tampilan awal, loading, data kosong, input tidak valid, tambah tugas, error memuat + coba lagi, error menyimpan. Tidak ada `Future.delayed` untuk membuat test lulus; dipakai `pump`/`pumpAndSettle` dan `Completer`.

#### 5. Uji alur utama (integrasi)
```dart
testWidgets('pengguna dapat menambahkan tugas', (tester) async {
  app.main();
  await tester.pumpAndSettle();
  // kosong ditolak → isi "Baca materi" → muncul di daftar
});
```

#### 6. Cegah regresi
Saat menulis widget test, ditemukan **2 bug nyata**:

| Bug | Bukti test merah | Perbaikan |
|---|---|---|
| Tombol "Coba lagi" memicu assertion `setState() callback argument returned a Future` | `error memuat menampilkan tombol coba lagi yang berfungsi` gagal | `_reload()` memakai closure bertubuh blok |
| Setelah simpan **berhasil** muncul SnackBar "Gagal menyimpan tugas" (assertion di atas tertangkap `catch`) | `simpan berhasil tidak menampilkan pesan gagal`: `Found 1 widget with text "Gagal menyimpan tugas, coba lagi."` | `try` hanya membungkus `addTask`, reload dilakukan setelah sukses |

```dart
// SEBELUM (bug): closure panah mengembalikan Future hasil assignment
void _reload() => setState(() => _tasks = widget.service.loadTasks());

// SESUDAH
void _reload() {
  setState(() {
    _tasks = widget.service.loadTasks();
  });
}
```
Test regresi `simpan berhasil tidak menampilkan pesan gagal` gagal sebelum perbaikan dan lulus sesudahnya.

#### Hasil Run
| Tampilan awal | Input tidak valid | Tugas ditambah | Error memuat |
|---|---|---|---|
| ![alt text](screenshots/01-tampilan-awal.png) | ![alt text](screenshots/02-input-tidak-valid.png) | ![alt text](screenshots/03-tugas-berhasil-ditambah.png) | ![alt text](screenshots/04-error-memuat.png) |

> Screenshot dirender dari widget aplikasi melalui `screenshot_test/screenshots_test.dart`.

---
### Hasil Pemeriksaan
#### flutter analyze
```text
PS ...\12-week-12-testing-quality-assurance\Source Code\testing_lab> flutter analyze
Analyzing testing_lab...
No issues found! (ran in 4.6s)
```

#### flutter test --coverage
```text
PS ...\12-week-12-testing-quality-assurance\Source Code\testing_lab> flutter test --coverage
00:00 +0: isValidTaskTitle menerima judul yang berisi teks
00:00 +1: isValidTaskTitle menolak teks kosong atau hanya spasi
00:00 +2: isValidTaskTitle nilai batas: tepat 50 karakter diterima
00:00 +3: isValidTaskTitle nilai batas: 51 karakter ditolak
00:00 +4: isValidTaskTitle spasi awal/akhir tidak dihitung dalam panjang
00:00 +5: validateTaskTitle memberi pesan yang sesuai untuk tiap kesalahan
00:01 +6: menampilkan judul halaman dan tugas awal
00:01 +8: menampilkan pesan saat data kosong
00:01 +9: input tidak valid menampilkan pesan dan tidak menyimpan
00:02 +10: pengguna dapat menambahkan tugas
00:02 +11: simpan berhasil tidak menampilkan pesan gagal
00:02 +12: error memuat menampilkan tombol coba lagi yang berfungsi
00:02 +13: error saat menyimpan menampilkan SnackBar
00:03 +14: TaskService meneruskan data dari repository
00:03 +15: TaskService error repository diteruskan, bukan diubah menjadi list kosong
00:03 +16: TaskService menyimpan judul yang sudah di-trim
00:03 +17: TaskService judul tidak valid ditolak dan tidak disimpan
00:03 +18: All tests passed!
```

Cakupan (`coverage/lcov.info`):
| File | Baris tercakup |
|---|---|
| `lib/domain/is_valid_task_title.dart` | 5/5 (100%) |
| `lib/domain/task_service.dart` | 7/9 (77,8%) |
| `lib/ui/task_list_page.dart` | 58/59 (98,3%) |
| **Total** | **70/73 (95,9%)** |

Cakupan hanya menunjukkan baris yang dijalankan, bukan jaminan semua perilaku diperiksa. Karena itu setiap test memiliki `expect` pada hasil yang bermakna, bukan sekadar memanggil kode.

#### Integration test
```text
PS ...\testing_lab> flutter test integration_test/app_test.dart -d windows
Building Windows application...                                    23.8s
√ Built build\windows\x64\runner\Debug\testing_lab.exe
00:00 +0: pengguna dapat menambahkan tugas
00:01 +1: (tearDownAll)
00:01 +1: All tests passed!
```
Kendala: tidak ada emulator/perangkat Android aktif saat pengerjaan, sehingga integration test dijalankan di perangkat **Windows desktop**. Untuk Android cukup ganti device: `flutter test integration_test/app_test.dart -d <device_id>`.

#### Temuan yang belum selesai
- Integration test belum diulang di perangkat Android.
- `main.dart` dan `InMemoryTaskRepository` belum masuk perhitungan cakupan unit test.
- Aturan judul duplikat belum ditentukan sehingga belum diuji.

---
### Tugas
1. Tes unit dan widget untuk fitur utama (sukses, input tidak valid, error). ✔ 17 unit/widget test + 1 test regresi.
2. Satu tes integrasi untuk alur utama, beserta perintah dan kendala. ✔
3. Skenario, hasil `flutter test`, hasil analisis, dan temuan yang belum selesai dicatat (REDMI + `docs/test-plan.md`). ✔
4. Perubahan dikirim lewat repository Git. ✔

#### Cara Menjalankan
```bash
cd "12-week-12-testing-quality-assurance/Source Code/testing_lab"
flutter pub get
flutter test                       # unit + widget
flutter test --coverage            # + coverage/lcov.info
flutter test integration_test/app_test.dart -d windows   # atau -d <device_id> Android
flutter analyze
```

---
### Refleksi
**1. Bug apa yang paling mungkin terlewat tanpa pengujian yang ditulis?**
Bug setelah simpan berhasil yang tetap memunculkan SnackBar "Gagal menyimpan". Saat dicoba manual, tugas tetap tampil di daftar sehingga kelihatannya berjalan normal; masalahnya baru terlihat ketika test secara eksplisit memeriksa bahwa pesan gagal *tidak* muncul. Bug ini hanya muncul di mode debug (assertion), jadi sangat mudah lolos ke rilis sebagai perilaku aneh yang sulit direproduksi.

**2. Bagian mana yang perlu fake, dan bagaimana fake membuat pengujian lebih konsisten?**
Sumber data (`TaskRepository`). Dengan `FakeTaskRepository` saya bisa memaksa kondisi yang sulit dibuat dengan data asli: error server, respons yang ditahan untuk melihat loading, atau gagal saat menyimpan. Hasilnya selalu sama di setiap run karena tidak bergantung pada jaringan, waktu, atau data bersama.

**3. Apa perbedaan nilai pengujian widget dan pengujian integrasi pada fitur Anda?**
Widget test cepat (seluruh suite ~3 detik) dan bisa menguji banyak variasi state dengan fake, sehingga cocok untuk menangkap bug logika UI seperti dua bug di atas. Integration test menjalankan aplikasi asli (`app.main()` dengan repository sebenarnya) di perangkat sehingga membuktikan bagian-bagian benar-benar tersambung, tetapi lebih lambat (build ~24 detik) sehingga cukup untuk satu alur utama.
