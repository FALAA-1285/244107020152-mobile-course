# Penggunaan AI untuk Analisis Log – Minggu 14

## 1. Log yang dianalisis

Log berasal dari error nyata pada aplikasi daftar tugas yang sama (ditemukan di minggu 12 saat tombol "Coba lagi" ditekan). Sebelum diberikan ke AI, log disamarkan:

| Disamarkan | Alasan |
|---|---|
| Path lokal (`C:/Coolyeah/...`, nama folder pengguna) | Mengandung nama/struktur folder pribadi |
| Hash object (`#602d3`) | Tidak berguna untuk analisis |
| ID perangkat, email, token | Tidak ada di log ini; tetap dicek sebelum dikirim |

Log setelah disamarkan:

```text
The following assertion was thrown while handling a gesture:
setState() callback argument returned a Future.
The setState() method on _TaskListPageState#<hash> was called with a closure or method that returned
a Future. Maybe it is marked as "async".
Instead of performing asynchronous work inside a call to setState(), first execute the work (without
updating the widget state), and then synchronously update the state inside a call to setState().

When the exception was thrown, this was the stack:
#0      State.setState.<anonymous closure> (package:flutter/src/widgets/framework.dart:1204:9)
...
This was caught by the test expectation on the following line:
  file:///<project>/test/task_list_page_test.dart line 86
```

## 2. Prompt

```text
Kamu membantu triage crash aplikasi Flutter 3.47 (Dart 3.13). Berikut log yang sudah
disamarkan dari build uji. Berikan maksimal 2 hipotesis akar masalah. Untuk tiap hipotesis:
bukti dari log, langkah reproduksi, dan test yang bisa membuktikannya. Jangan mengarang API;
tandai bagian yang tidak pasti.
[log di atas]
```

## 3. Hipotesis AI dan verifikasi

| # | Hipotesis AI | Verifikasi | Hasil |
|---|---|---|---|
| H1 | Pemanggilan `setState` dengan closure yang mengembalikan Future; kandidat terkuat adalah fungsi reload yang memakai closure panah `setState(() => _tasks = loadTasks())` (AI menandai ini sebagai dugaan karena stack trace terpotong) | Baca kode `_reload()` di `task_list_page.dart` → benar memakai closure panah. Test widget `error memuat menampilkan tombol coba lagi yang berfungsi` reproduksi assertion | **Diterima** – terbukti |
| H2 | Assertion yang sama terjadi di jalur simpan dan tertangkap `catch`, sehingga pengguna melihat pesan gagal palsu | Test regresi `simpan berhasil tidak menampilkan pesan gagal` → `Found 1 widget with text "Gagal menyimpan tugas, coba lagi."` | **Diterima** – terbukti |
| – | Saran tambahan AI: "bungkus `setState` dengan `Future.microtask`" | Tidak menyelesaikan akar masalah dan menunda update UI | **Ditolak** – perbaikan yang benar adalah closure bertubuh blok |

Perbaikan dan test regresi sudah ada sejak minggu 12 dan ikut ke kandidat beta ini.

## 4. Data yang TIDAK dikirim ke AI maupun layanan monitoring

- Isi judul tugas pengguna, email, token, ID pengguna, URL privat.
- Analytics hanya menerima nama event + parameter non-sensitif, disaring `AnalyticsGuard` (kunci seperti `email`, `*_token`, `nim`, `user_id` dibuang; nilai mirip email/nomor panjang dibuang).
