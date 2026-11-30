# AI Prompt Challenge – Minggu 4 (Comment Repository Layer)

Project: `Resource/week4_api`.

## Prompt yang Digunakan

```
Buatkan repository layer Flutter untuk endpoint GET /comments?postId={id}
dari JSONPlaceholder menggunakan Dio + flutter_riverpod.
Requirements:
- Model Comment dengan fromJson aman null (postId, id, name, email, body).
- CommentRepository dengan method fetchComments(postId) + timeout 10 detik.
- AsyncNotifierProvider dengan penanganan error otomatis (AsyncError)
  dan fungsi pesan error ramah pengguna untuk timeout, connection error, 404, dan 500.
- Satu unit test untuk fromJson dengan field yang hilang.
Jelaskan setiap bagian kode dalam komentar.
```

## Output Awal AI

AI menghasilkan 5 file:

| File | Deskripsi |
|---|---|
| `lib/data/models/comment.dart` | Model Comment dengan `fromJson` dan `toJson` |
| `lib/data/repositories/comment_repository.dart` | Repository dengan method `fetchComments(postId)` |
| `lib/data/comment_providers.dart` | Provider Riverpod untuk Comment |
| `lib/pages/comment_list_page.dart` | Halaman UI daftar komentar |
| `test/comment_test.dart` | Unit test: 5 test case termasuk edge case |

## Perbaikan yang Dilakukan

**1. `fromJson` tidak benar-benar aman dari tipe salah**

Output awal AI menggunakan pola `as num?` (direct cast):
```dart
// SALAH Output awal AI — crash jika field bertipe salah (misal String)
postId: (json['postId'] as num?)?.toInt() ?? 0,
```

Saat diuji dengan edge case test (field bertipe salah seperti `'postId': 'bukan angka'`), hasilnya **crash** dengan error:
```
type 'String' is not a subtype of type 'num?' in type cast
```

**Perbaikan**: menggunakan pengecekan `is` sebelum cast:
```dart
// BENAR Perbaikan — aman dari tipe salah
postId: json['postId'] is num ? (json['postId'] as num).toInt() : 0,
```

**2. `FamilyAsyncNotifier` tidak tersedia di Riverpod 3**

Output awal AI menggunakan `FamilyAsyncNotifier<List<Comment>, int>` yang **tidak ada di Riverpod 3.4.3**. Ini menyebabkan **9 error** saat `flutter analyze`.

**Perbaikan**: menggunakan `FutureProvider.family` yang lebih sederhana dan kompatibel:
```dart
// SALAH Output awal — tidak ada di Riverpod 3
class CommentListNotifier extends FamilyAsyncNotifier<List<Comment>, int> { ... }

// Perbaikan — kompatibel dengan Riverpod 3.4.3
final commentListProvider = FutureProvider.family<List<Comment>, int>((ref, postId) {
  final repository = ref.watch(commentRepositoryProvider);
  return repository.fetchComments(postId);
});
```

## AI Verification Checklist

| No | Pertanyaan Verifikasi | Hasil |
|---|---|---|
| 1 | Apakah UI memanggil Dio secara langsung (dilarang) atau lewat repository? | LOLOS. **Lewat repository** — UI hanya mengakses `commentListProvider`, tidak ada import Dio di halaman UI |
| 2 | Apakah `fromJson` aman null, atau masih memakai cast langsung yang bisa crash? | DIPERBAIKI. **Awalnya pakai `as num?` yang crash pada tipe salah**, diperbaiki menjadi pengecekan `is` |
| 3 | Apakah semua tipe `DioExceptionType` dipetakan ke pesan pengguna? | LOLOS. **Ya** — `friendlyErrorMessage()` di `providers.dart` menangani: timeout, connectionError, badResponse (404, 401/403, lainnya), dan default |
| 4 | Apakah baseUrl/timeout terpusat di satu client? | LOLOS. **Ya** — dikonfigurasi di `api_client.dart` (baseUrl + timeout 10 detik), bukan di tiap method repository |
| 5 | Apakah test menguji kasus field hilang + edge case? | LOLOS. **Ya** — 5 test: happy path, field hilang, JSON kosong, tipe field salah, dan toJson roundtrip |
| 6 | Apakah `flutter analyze` dan `flutter test` lolos? | DIPERBAIKI. **Awalnya gagal** (9 error analyze + 1 test gagal), setelah perbaikan: **No issues found** dan **All 5 tests passed** |

## Hasil Testing

```
flutter analyze:
  Analyzing week4_api...
  No issues found! (ran in 1.0s)

flutter test test/comment_test.dart:
  00:00 +0: Comment.fromJson parsing JSON lengkap menghasilkan Comment yang benar
  00:00 +1: Comment.fromJson field yang hilang menggunakan nilai default tanpa crash
  00:00 +2: Comment.fromJson JSON kosong menghasilkan semua nilai default
  00:00 +3: Comment.fromJson tipe field salah menggunakan fallback default tanpa crash
  00:00 +4: Comment.fromJson toJson menghasilkan Map yang sesuai
  00:00 +5: All tests passed!
```

## Kesimpulan

AI berhasil menghasilkan struktur kode yang baik (repository pattern, provider layer, UI terpisah), namun terdapat **3 masalah** yang membutuhkan perbaikan manual:
1. `fromJson` tidak benar-benar aman dari tipe field yang salah — hanya aman dari null, bukan wrong type.
2. API Riverpod yang digunakan (`FamilyAsyncNotifier`) tidak tersedia di versi 3.4.3 — AI tidak memeriksa kompatibilitas versi.
3. Doc comment mengandung angle bracket yang diinterpretasikan sebagai HTML.

**Pelajaran**: Output AI harus selalu diverifikasi dengan `flutter analyze`, `flutter test`, dan edge case testing sebelum diterima. Jangan langsung menerima kode AI tanpa menjalankan dan mengujinya.
