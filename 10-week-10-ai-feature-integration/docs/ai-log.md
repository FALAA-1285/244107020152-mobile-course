# AI Log – Minggu 10 (Integrasi Fitur AI)

Fitur yang diintegrasikan: **chat asisten akademik (LLM, Gemini) dengan streaming**.
Project: `Source Code/campus_ai_chat`.

---

## 1. Prompt di dalam aplikasi (dikirim ke Gemini)

### System prompt (`lib/features/chat/data/gemini_chat_service.dart`)
```text
Kamu adalah asisten akademik kampus untuk mahasiswa. Jawab dalam bahasa Indonesia,
singkat (maksimal 5 kalimat), dan sopan. Jika pertanyaan di luar urusan akademik/kampus,
tolak dengan halus. Jangan meminta atau mengulang data pribadi (NIK, nomor telepon,
alamat). Jika tidak yakin, katakan tidak tahu dan sarankan menghubungi bagian akademik.
```

| Komponen | Isi |
|---|---|
| System prompt | Peran asisten akademik, bahasa, panjang maksimal, larangan data pribadi |
| User prompt | Pertanyaan mahasiswa yang **sudah disamarkan** oleh `Redactor` |
| Konteks | Maksimal 10 pesan terakhir (`historyLimit`) agar token/biaya terkendali |
| Batas | `temperature: 0.4`, `maxOutputTokens: 512` |

### Contoh user prompt dan hasil redaksi
```text
Input pengguna : NIK saya 3507123456789012, HP 081234567890
Dikirim ke AI  : NIK saya [NIK], HP [TELEPON]
```

## 2. Prompt ke AI coding assistant (pembuatan fitur)

```text
[Peran]   Senior Flutter developer.
[Konteks] Flutter 3.47 / Dart 3.13, flutter_riverpod 3.4.3, http 1.6.0,
          flutter_secure_storage 11.2.0. Arsitektur feature-first seperti minggu 7–9.
[Tugas]   Buat fitur chat asisten kampus memakai Gemini REST API dengan streaming,
          API key di flutter_secure_storage, fallback offline saat AI error,
          redaksi data pribadi sebelum dikirim, dan batas request per hari.
[Batas]   API key tidak boleh ada di source code/URL. Presentation tidak meng-import data.
          Semua layanan AI di belakang interface agar bisa diganti fake saat test.
[Output]  Kode per file + unit test (service, controller, redaksi) + widget test dialog fallback.
```

## 3. Output awal AI dan verifikasi

| Bagian | Output awal | Verifikasi | Keputusan |
|---|---|---|---|
| Endpoint | Contoh codelab: `v1beta/models/gemini-pro:generateContent?key=$apiKey` | Model `gemini-pro` versi lama; key di query string berisiko tercatat di log URL/proxy | **Diubah**: `:streamGenerateContent?alt=sse`, key lewat header `x-goog-api-key`, model bisa diganti `--dart-define=GEMINI_MODEL=...`. Dibuktikan test `mengirim key lewat header` (cek `queryParameters` tidak memuat `key`) |
| Paket | Contoh codelab: `riverpod: ^2.5.0` | Aplikasi Flutter memerlukan `flutter_riverpod`; project lain di repo memakai 3.4.3 | **Diubah** ke `flutter_riverpod: ^3.4.3` |
| Fallback | Contoh codelab: `showDialog` di dalam `try/catch` tanpa `context` widget | Logika UI tercampur dengan pemanggilan service | **Refactor**: controller menyimpan `lastError`, UI memakai `ref.listen` untuk menampilkan dialog "Layanan AI Sibuk" |
| `GeminiChatService` | Field privat `_keyStore` diisi dari parameter bernama | `flutter analyze` → 1 issue `prefer_initializing_formals` | **Diperbaiki** menjadi `required this.keyStore` |
| `OfflineFaqService` | Pencocokan kata kunci berurutan, `jadwal` di urutan awal | **Test merah**: `jadwal UTS?` dijawab info jadwal kuliah, bukan info UTS (`Expected: contains 'UTS'`) | **Diperbaiki**: topik spesifik (KRS, UTS, cuti, Wi-Fi) dicek sebelum `jadwal`; ditambah test regresi |

Bukti test merah sebelum perbaikan:

```text
Expected: contains 'UTS'
  Actual: 'Jadwal kuliah terbaru dapat dilihat di menu Jadwal SIAKAD atau papan pengumuman jurusan.'
   Which: does not contain 'UTS'
test\chat_controller_test.dart 63:5
00:03 +18 -1: Some tests failed.
```

## 4. Uji dengan Gemini asli

Uji otomatis memakai `MockClient` (paket `http/testing.dart`) yang mengirim respons SSE
dengan format Gemini, sehingga test tidak memerlukan internet maupun API key.

Untuk uji manual dengan API key pribadi:
1. Jalankan `flutter run`, tekan ikon kunci, tempel API key dari Google AI Studio.
2. Ajukan pertanyaan akademik; jawaban muncul bertahap (streaming) dengan label `AI · Gemini`.
3. Matikan internet lalu kirim pertanyaan → dialog **Layanan AI Sibuk** + jawaban FAQ offline.

> API key, respons mentah, dan log jaringan tidak disertakan di repository.

## 5. Bukti akhir

```text
$ flutter analyze
Analyzing campus_ai_chat...
No issues found! (ran in 3.4s)

$ flutter test
00:02 +21: All tests passed!
```
