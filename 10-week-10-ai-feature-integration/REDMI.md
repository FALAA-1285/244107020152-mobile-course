# Integrasi Fitur AI (AI Feature Integration)
Tujuan pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. memahami cara mengintegrasikan LLM API ke aplikasi mobile;
2. merancang chat interface dengan streaming;
3. mengenal integrasi OCR, Speech-to-Text, dan Image Understanding;
4. menerapkan prompt design yang aman;
5. menangani privasi, biaya, error handling, dan fallback;
6. mengevaluasi UX fitur AI.

---
### Konsep Integrasi AI di Mobile

#### Jenis fitur AI
| Fitur | Contoh di aplikasi kampus |
|---|---|
| Chat asisten (LLM) | Tanya jawab prosedur akademik |
| OCR | Membaca teks KTM, struk, papan pengumuman (`image_picker` → AI) |
| Speech-to-Text | Pertanyaan lewat suara (`record` → AI) |
| Image Understanding | Deskripsi gambar/poster |
| Recommendation | Saran mata kuliah/kegiatan |

#### Arsitektur
```text
Flutter UI  <-->  AI API Layer (http, HTTPS)  <-->  Gemini API
     |                 |
     |                 +--> Local cache / FAQ offline (fallback)
     +--> flutter_secure_storage (API key)
(Backend opsional: auth, log, batching, kuota server-side)
```
Aturan: API key **tidak** di source code, disimpan di `flutter_secure_storage`; perhatikan biaya & rate limit; sediakan fallback lokal.

#### Prompt design
| Komponen | Fungsi | Implementasi |
|---|---|---|
| System prompt | Menetapkan peran & aturan | Asisten akademik, bahasa Indonesia, maks. 5 kalimat, tolak data pribadi |
| User prompt | Pertanyaan pengguna | Disamarkan dulu oleh `Redactor` |
| Konteks | Riwayat percakapan | 10 pesan terakhir (`historyLimit`) |
| Batas | Kontrol output | `temperature 0.4`, `maxOutputTokens 512` |

---
### Praktikum: Chat Asisten Kampus dengan Streaming

#### Langkah 1 – Dependensi (`pubspec.yaml`)
```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^3.4.3
  http: ^1.6.0
  flutter_secure_storage: ^11.2.0
```
> Contoh codelab memakai `riverpod: ^2.5.0`; untuk aplikasi Flutter yang dipakai adalah `flutter_riverpod` dan versinya disamakan dengan minggu sebelumnya (3.4.3).

#### Langkah 2 – `AiService` (Gemini)
File `lib/features/chat/data/gemini_chat_service.dart`:
- membaca key `ai_api_key` dari secure storage, melempar `AiException(missingKey)` bila kosong;
- `POST .../v1beta/models/$geminiModel:streamGenerateContent?alt=sse` dengan header `x-goog-api-key`;
- membaca Server-Sent Events baris per baris dan mengambil `candidates[0].content.parts[].text`;
- memetakan status HTTP ke error ramah (400/401/403 → key salah, 429 → kuota, lainnya → server sibuk), timeout 30 detik.

```dart
final request = http.Request('POST', endpoint(geminiModel))
  ..headers.addAll({
    'Content-Type': 'application/json',
    'x-goog-api-key': key,          // bukan ?key= di URL
  })
  ..body = jsonEncode(buildBody(history));
```

#### Langkah 3 – `ChatScreen` dengan streaming dan indikator loading
`ChatController` (Riverpod `Notifier`) menambahkan bubble asisten kosong, lalu setiap potongan stream ditambahkan ke bubble tersebut sehingga jawaban muncul bertahap. Selama menunggu potongan pertama tampil indikator "Asisten sedang mengetik...", dan tombol kirim dinonaktifkan.

```dart
await for (final chunk in service.streamReply(history)) {
  buffer.write(chunk);
  _replaceLast(ChatMessage(role: ChatRole.assistant, text: buffer.toString()));
}
```

#### Struktur Project
```text
lib/
├── main.dart                       # composition root (secure storage, Gemini, FAQ offline)
├── core/
│   ├── redactor.dart               # samarkan email, NIK, NIM, nomor HP
│   └── daily_quota.dart            # batas request per hari
└── features/chat/
    ├── domain/  (ai_chat_service.dart, api_key_store.dart, chat_message.dart)
    ├── data/    (gemini_chat_service.dart, api_key_store.dart, offline_faq_service.dart)
    └── presentation/
        ├── chat_controller.dart
        ├── pages/chat_screen.dart
        └── widgets/ (message_bubble.dart, api_key_dialog.dart)
```

#### Hasil Run
Tampilan awal:

![alt text](screenshots/01-chat-kosong.png)

Jawaban streaming dan redaksi data pribadi (NIK/HP berubah menjadi `[NIK]`/`[TELEPON]` sebelum dikirim, banner berubah):

![alt text](screenshots/02-streaming-dan-redaksi.png)

Fallback saat AI error: dialog **Layanan AI Sibuk** + jawaban sementara dari FAQ offline:

![alt text](screenshots/03-dialog-fallback.png)

Mode offline (jawaban dari FAQ di perangkat):

![alt text](screenshots/04-mode-offline.png)

Pengaturan API key (input tersamar, key tersimpan hanya ditampilkan 4 karakter terakhir):

![alt text](screenshots/05-dialog-api-key.png)

> Screenshot dirender dari widget aplikasi melalui `screenshot_test/screenshots_test.dart`. Jawaban "AI · Gemini" pada screenshot berasal dari layanan demo (tanpa API key asli) agar tidak ada key/respons pribadi di repository.

---
### Modul OCR, Speech-to-Text, dan Image Understanding
Karena semua layanan berada di belakang interface `AiChatService`, modul lain dapat ditambahkan dengan pola yang sama:
| Modul | Input | Paket | Alur |
|---|---|---|---|
| OCR | Foto KTM/struk/pengumuman | `image_picker` | gambar → base64 `inline_data` → Gemini → teks |
| Speech-to-Text | Rekaman suara | `record` | audio → Gemini/STT → teks → chat |
| Image Understanding | Gambar | `image_picker` | gambar + prompt "deskripsikan" → Gemini |

Pada minggu ini fitur yang diimplementasikan penuh adalah **chat (LLM)**.

---
### Risiko dan Mitigasi (Privasi & Biaya)
| Risiko | Mitigasi di aplikasi | Bukti |
|---|---|---|
| Bocor data pribadi ke pihak ketiga | `Redactor` menyamarkan email, NIK, NIM, nomor HP sebelum dikirim; banner peringatan; system prompt melarang meminta data pribadi | Test `data pribadi disamarkan sebelum dikirim ke AI` |
| API key bocor | Key di `flutter_secure_storage`, dikirim via header bukan URL, tidak ada di source code | Test `mengirim key lewat header` |
| Biaya melonjak | `DailyQuota` 20 request/hari; riwayat dibatasi 10 pesan; `maxOutputTokens 512` | Test `kuota habis tidak memanggil AI sama sekali`, `riwayat dipotong` |
| API error/down/timeout | Pesan ramah, dialog "Layanan AI Sibuk", fallback FAQ offline, tombol mode offline | Widget test `error AI menampilkan dialog fallback` |
| Respons tidak relevan | System prompt membatasi topik akademik; jawaban diberi label sumber (AI/FAQ) | Label `AI · Gemini` / `FAQ offline` di UI |
| Kuota di klien bisa diakali | Dicatat sebagai risiko sisa: kuota harus ditegakkan juga di backend | – |

---
### Fallback
```dart
} on AiException catch (e) {
  await _fallback(history, e);   // jawaban FAQ offline + simpan lastError
}
...
ref.listen(chatControllerProvider.select((s) => s.lastError), (_, error) {
  if (error != null) _showFallbackDialog(error); // "Layanan AI Sibuk"
});
```

---
### AI Challenge
#### 1. Prompt Awal
```text
[Peran] Senior Flutter developer. [Konteks] Flutter 3.47, flutter_riverpod 3.4.3, http 1.6.0,
flutter_secure_storage 11.2.0, feature-first. [Tugas] Fitur chat asisten kampus memakai Gemini
dengan streaming, API key di secure storage, fallback offline, redaksi data pribadi, batas request
per hari. [Batas] Key tidak boleh di source code/URL; presentation tidak meng-import data.
[Output] Kode per file + unit test + widget test dialog fallback.
```

#### 2. Output Awal AI
AI menghasilkan service Gemini, controller streaming, layar chat, redaktor, kuota harian, FAQ offline, dan test. Contoh kode pada codelab dijadikan titik awal (model `gemini-pro`, key di query string `?key=`, `riverpod ^2.5.0`).

#### 3. Perbaikan yang Dilakukan
| No | Masalah | Perbaikan |
|---|---|---|
| 1 | API key di query string URL | Header `x-goog-api-key`, dibuktikan dengan test |
| 2 | Model `gemini-pro` & endpoint non-streaming | `streamGenerateContent?alt=sse`, model lewat `--dart-define` |
| 3 | `riverpod` bukan `flutter_riverpod` | Diganti `flutter_riverpod ^3.4.3` |
| 4 | `flutter analyze`: `prefer_initializing_formals` | `required this.keyStore` |
| 5 | **Test merah**: "jadwal UTS?" dijawab info jadwal kuliah | Urutan FAQ: topik spesifik sebelum kata umum `jadwal` + test regresi |

Detail lengkap ada di [`docs/ai-log.md`](docs/ai-log.md).

#### 4. Hasil Testing
```text
PS ...\10-week-10-ai-feature-integration\Source Code\campus_ai_chat> flutter analyze
Analyzing campus_ai_chat...
No issues found! (ran in 3.4s)

PS ...\10-week-10-ai-feature-integration\Source Code\campus_ai_chat> flutter test
00:00 +0: streaming menggabungkan potongan menjadi satu jawaban AI
00:00 +1: data pribadi disamarkan sebelum dikirim ke AI
00:00 +2: error AI memakai jawaban FAQ offline dan menyimpan error
00:00 +3: kuota habis tidak memanggil AI sama sekali
00:00 +4: mode offline menjawab dari FAQ tanpa memanggil AI
00:00 +5: pesan kosong diabaikan
00:00 +6: mengirim pertanyaan menampilkan jawaban streaming
00:01 +7: error AI menampilkan dialog fallback dan bisa pindah offline
00:02 +8: mengirim key lewat header dan menggabungkan potongan SSE
00:02 +9: tanpa API key melempar missingKey tanpa request jaringan
00:02 +10: status 429 dipetakan menjadi error kuota
00:02 +11: riwayat dipotong sesuai historyLimit untuk menghemat token
00:02 +12: parseSseLine baris non-data diabaikan
00:02 +13: parseSseLine prompt diblokir melempar AiException blocked
00:02 +14: Redactor menyamarkan email, NIK, nomor HP, dan NIM
00:02 +15: Redactor format +62 juga disamarkan
00:02 +16: Redactor teks tanpa data pribadi tidak berubah
00:02 +17: DailyQuota menolak request setelah batas harian
00:02 +18: DailyQuota kuota kembali penuh di hari berikutnya
00:02 +19: OfflineFaqService topik spesifik menang atas kata kunci umum "jadwal"
00:02 +20: OfflineFaqService pertanyaan di luar FAQ mendapat jawaban fallback
00:02 +21: All tests passed!
```

---
### Tugas (Mini Project / Industry Challenge)
1. Integrasi satu fitur AI (chat LLM dengan streaming) ke aplikasi kampus. ✔
2. Prompt sistem, user prompt, dan output awal AI di `docs/ai-log.md`. ✔
3. Bukti `flutter analyze` + `flutter test` (di atas). ✔
4. Tabel risiko dan mitigasi privasi serta biaya (di atas). ✔
5. Folder `10-week-10-ai-feature-integration/` berisi `Source Code/` (lib/, test/), `docs/`, `REDMI.md`, `screenshots/`. ✔

#### Cara Menjalankan
```bash
cd "10-week-10-ai-feature-integration/Source Code/campus_ai_chat"
flutter pub get
flutter run                                   # isi API key lewat ikon kunci
flutter run --dart-define=GEMINI_MODEL=gemini-2.5-flash   # opsional: ganti model
flutter test
```

---
### Refleksi
**1. Fitur AI apa yang Anda integrasikan dan mengapa?**
Chat asisten akademik. Pertanyaan seperti KRS, jadwal UTS, atau cuti sering berulang dan jawabannya tersebar di banyak tempat. LLM memberi jawaban singkat dalam bahasa natural, sementara FAQ offline tetap menjamin jawaban dasar saat AI tidak tersedia.

**2. Bagaimana Anda melindungi privasi pengguna?**
Pesan disamarkan dulu oleh `Redactor` (email, NIK, NIM, nomor HP) sebelum disimpan di state maupun dikirim ke Gemini, pengguna diberi banner peringatan, system prompt melarang AI meminta data pribadi, dan API key disimpan di secure storage serta dikirim lewat header, bukan URL.

**3. Bagaimana fallback jika AI error?**
Setiap error (`AiException`: key kosong/salah, kuota, jaringan, server, prompt diblokir) ditangkap controller. Bubble asisten diganti jawaban FAQ offline berlabel "FAQ offline", lalu UI menampilkan dialog "Layanan AI Sibuk" dengan pilihan pindah ke mode offline. Aplikasi tidak pernah menampilkan stack trace ke pengguna.

**4. Satu hal yang dipelajari tentang UX fitur AI di mobile?**
Streaming sangat memengaruhi persepsi kecepatan: jawaban yang muncul bertahap terasa jauh lebih responsif daripada menunggu satu respons utuh. Selain itu pengguna perlu tahu *dari mana* jawaban berasal, sehingga label sumber (AI atau FAQ offline) penting untuk membangun kepercayaan.
