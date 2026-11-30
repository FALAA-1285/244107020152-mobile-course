# AI Challenge – Minggu 3 (StatsPage dengan Riverpod)

Project: `Resource/ai_challenge`.

## 1. Prompt Awal
```text
Buatkan halaman Flutter bernama StatsPage menggunakan flutter_riverpod.
Requirements:
- ConsumerWidget dengan satu AsyncNotifierProvider yang mensimulasikan
  pengambilan data statistik (delay 2 detik, kadang gagal 30%).
- UI harus menangani loading (spinner), error (pesan + tombol retry),
  dan success (ListView 3 item).
- Berikan unit test untuk notifier-nya.
Jelaskan setiap bagian kode dalam komentar.
```

## 2. Output Awal AI
AI merespons dengan meng-install paket `flutter_riverpod` dan men-_generate_ dua file baru, yaitu:
- **`lib/stats_page.dart`**: Implementasi model `StatData`, kelas `StatsNotifier` (turunan `AsyncNotifier`) yang memiliki _method_ tersendiri untuk _fetch_ API tersimulasi, serta widget UI (`ConsumerWidget`) yang mengelola fungsionalitas UI _loading_, _error_, dan _success data list_ menggunakan pola _pattern matching_ `.when()`.
- **`test/stats_page_test.dart`**: Sebuah kerangka _unit test_ awal menggunakan `ProviderContainer` milik Riverpod yang mengujicobakan 3 kondisi: data sukses dimuat, pengambilan data gagal dilempar via Mock, serta mekanisme *retry* ketika terjadi _error_. 

Pada versi awal tes ini, asersi menggunakan _type checking_ statis seperti `isA<AsyncError<List<StatData>>>()` dan kode mengeksekusi asersi dengan me-_wait_ properti masa depan _provider_-nya, contoh: `await container.read(statsProvider.future)`.

## 3. Perbaikan yang Dilakukan
Ketika tes awal dijalankan, ditemukan galat bertipe `TimeoutException` yang membuat _test_ menjadi _hang_. Hal ini karena mekanisme internal `flutter_test` menelan _unhandled exception_ ketika melakukan eksekusi asynchronous yang dikelola oleh _future_ bawaan Riverpod. Saya lantas melakukan serangkaian _troubleshooting_ dan mengaplikasikan perbaikan berikut:

1. **Perubahan Metode Pengecekan Error:** Pada Riverpod 2.0, ketika _error_ terjadi di waktu _build_ (inisialisasi), _state_ internal bisa berwujud `AsyncLoading` dengan memuat `.error` di dalamnya (sehingga pengecekan `isA<AsyncError>` menjadi salah secara struktur). Solusinya adalah mengubah asersi menjadi `expect(state.hasError, true)` dan `expect(state.hasValue, true)`.
2. **Pencegahan Timeout di Flutter Test:** Menghilangkan baris `await container.read(statsProvider.future);` pada skenario yang dijamin terjadi _error_, karena ini menghentikan sisa kode dari mengeksekusi tes secara normal pada lingkungan _test_. Sebagai gantinya, diberikan pemicu _listener_ untuk membangun _provider_, lalu ditunggu secukupnya dengan `await Future.delayed(const Duration(milliseconds: 100));` agar _event loop_ sempat menyelesaikan _microtask_-nya tanpa membuat _test_-nya bergantung selamanya pada _exception_.

## 4. Hasil Testing
Setelah perbaikan tes diaplikasikan, `flutter test test/stats_page_test.dart` memunculkan hasil yang stabil dan sukses sebagai berikut:

```text
00:00 +0: loading C:/Coolyeah/Semester 5/Pemrograman-Mobile/244107020152-mobile-course/03-week-3-Navigation-and-State-Management/Resource/ai_challenge/test/stats_page_test.dart
00:00 +0: StatsNotifier Unit Tests State awal harus AsyncData jika pengambilan data berhasil
00:00 +1: StatsNotifier Unit Tests State harus memiliki error jika pengambilan data gagal
00:00 +2: StatsNotifier Unit Tests Fungsi retry mengubah state dari error menjadi data jika kali kedua berhasil
00:00 +3: All tests passed!
```
## Verifikasi Implementasi AI (Checklist Riverpod)

- **Apakah state diubah secara immutable?** Ya, state diubah dengan meng-assign _instance_ baru (misalnya `state = const AsyncValue.loading()` dan `state = await AsyncValue.guard(...)`) tanpa melakukan mutasi variabel internal secara langsung (seperti metode `.add()`).
- **Apakah ref.watch hanya dipakai di dalam build, dan ref.read di callback?** Ya, pemantauan state (`ref.watch(statsProvider)`) dipanggil langsung dalam metode `build()` pada `StatsPage`, sedangkan fungsi pemicu (`ref.read(statsProvider.notifier).retry()`) secara eksklusif ditempatkan di dalam _callback_ tombol `onPressed`.
- **Apakah ketiga state AsyncValue benar-benar ditangani?** Ya, melalui `.when()`, UI dengan sadar merespons ketiga kondisi state tanpa terlewat: `data:` menampilkan ListView, `error:` merender pesan dan opsi `retry`, dan `loading:` memutar _spinner_ `CircularProgressIndicator`.
- **Apakah provider dideklarasikan dengan tipe eksplisit dan tidak duplikat?** Ya, variabel global memuat spesifikasi tipe generik yang eksplisit `AsyncNotifierProvider<StatsNotifier, List<StatData>>`, dan tidak tercampur / diduplikasi fungsinya.
- **Apakah kode AI memakai API Riverpod versi lama?** Tidak. Implementasinya modern; 100% menggunakan arsitektur Riverpod 2.x dengan `AsyncNotifier` (bukan pewaris tua `StateNotifier` apalagi pola _antipattern_ `StateProvider`) beserta widget reaktif masa kini `ConsumerWidget`.
- **Jalankan flutter analyze dan flutter test, apakah hasil AI lolos tanpa warning?** Ya. Sempat ada warning analitik yaitu `unnecessary_underscores` pada sintaksis penangkapan observer `(_, __)` di Unit Test, yang akhirnya telah diperbaiki menjadi `(_, _)`. `flutter analyze` lantas lolos bersih, begitu juga dengan evaluasi akhir `flutter test` yang mencetak "All tests passed!".
