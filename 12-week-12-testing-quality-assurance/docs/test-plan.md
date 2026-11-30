# Rencana dan Skenario Pengujian – Minggu 12

Aplikasi: `Source Code/testing_lab` (daftar tugas).

## Perilaku yang diuji

| ID | Skenario | Jenis | Kategori | File test |
|---|---|---|---|---|
| S-01 | Judul berisi teks diterima | Unit | Sukses | `is_valid_task_title_test.dart` |
| S-02 | Judul kosong / hanya spasi / tab-newline ditolak | Unit | Kasus tepi | `is_valid_task_title_test.dart` |
| S-03 | Tepat 50 karakter diterima, 51 ditolak | Unit | Nilai batas | `is_valid_task_title_test.dart` |
| S-04 | Spasi awal/akhir tidak dihitung panjang | Unit | Kasus tepi | `is_valid_task_title_test.dart` |
| S-05 | Service meneruskan data repository | Unit + fake | Sukses | `task_service_test.dart` |
| S-06 | Error repository diteruskan (tidak berubah jadi list kosong) | Unit + fake | Kegagalan | `task_service_test.dart` |
| S-07 | Judul disimpan dalam bentuk ter-trim | Unit + fake | Sukses | `task_service_test.dart` |
| S-08 | Judul tidak valid tidak disimpan | Unit + fake | Kegagalan | `task_service_test.dart` |
| S-09 | Tampilan awal: judul halaman + data | Widget | Sukses | `task_list_page_test.dart` |
| S-10 | Indikator loading saat data dimuat | Widget | State | `task_list_page_test.dart` |
| S-11 | Pesan saat data kosong | Widget | State | `task_list_page_test.dart` |
| S-12 | Input tidak valid menampilkan pesan | Widget | Kegagalan | `task_list_page_test.dart` |
| S-13 | Pengguna menambah tugas | Widget | Sukses | `task_list_page_test.dart` |
| S-14 | **Regresi**: simpan berhasil tidak memunculkan pesan gagal | Widget | Regresi | `task_list_page_test.dart` |
| S-15 | Error memuat → tombol "Coba lagi" memulihkan | Widget | Kegagalan | `task_list_page_test.dart` |
| S-16 | Error menyimpan → SnackBar | Widget | Kegagalan | `task_list_page_test.dart` |
| S-17 | Alur utama di perangkat: tolak kosong, lalu tambah tugas | Integrasi | Alur utama | `integration_test/app_test.dart` |

## Bug yang ditemukan oleh test

| ID | Gejala | Akar masalah | Bukti (test merah) | Perbaikan |
|---|---|---|---|---|
| BUG-01 | Tombol "Coba lagi" memicu assertion `setState() callback argument returned a Future` | `_reload() => setState(() => _tasks = loadTasks())`: closure panah mengembalikan nilai assignment (Future) | Test S-15 gagal | Closure setState bertubuh blok |
| BUG-02 | Setelah simpan **berhasil**, SnackBar "Gagal menyimpan tugas" muncul | `_reload()` (BUG-01) dipanggil di dalam `try`, assertion-nya tertangkap `catch` dan dianggap gagal simpan | Test S-14: `Found 1 widget with text "Gagal menyimpan tugas, coba lagi."` | `try` hanya membungkus `addTask`; reload dilakukan setelahnya |

## Hasil

| Pemeriksaan | Perintah | Hasil |
|---|---|---|
| Unit + widget | `flutter test --coverage` | 18 test lulus |
| Integrasi | `flutter test integration_test/app_test.dart -d windows` | 1 test lulus |
| Analisis | `flutter analyze` | No issues found |
| Cakupan | `coverage/lcov.info` | 70/73 baris (95,9%) dari file yang dimuat test |

## Temuan yang belum selesai

- Integration test dijalankan di Windows desktop karena tidak ada emulator Android aktif; perlu diulang di perangkat Android (`-d <device_id>`).
- `main.dart` dan `InMemoryTaskRepository` tidak termasuk perhitungan cakupan unit test (hanya dijalankan oleh integration test).
- Belum ada test untuk judul duplikat; aturan bisnisnya belum ditentukan.
