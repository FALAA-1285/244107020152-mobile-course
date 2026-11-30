# Laporan Optimasi Performa – Minggu 11

## 1. Lingkungan dan metode

| Item | Nilai |
|---|---|
| Flutter | 3.47.7 (Dart 3.13.5), mode **profile** |
| Perangkat | Windows 11 desktop (`flutter drive --profile -d windows`) |
| Data | `FakeCatalogApi` lokal 1000 item, latensi 50 ms, gambar asset 1600x1067 |
| Skenario | (1) muat awal sampai list tampil, (2) fling 6x ke bawah + 3x ke atas |
| Alat | `IntegrationTestWidgetsFlutterBinding.traceAction` → `TimelineSummary` (data yang sama dengan tab Performance DevTools), widget test penghitung rebuild & ImageCache |

Perintah:
```bash
flutter drive --profile -d windows \
  --driver=test_driver/perf_driver.dart \
  --target=integration_test/scroll_perf_test.dart
```
File ringkasan timeline disalin ke [`docs/profiling/`](profiling/).

> Tidak ada emulator/ponsel Android yang terhubung saat pengukuran, sehingga profil frame diambil di desktop. Pengukuran memori gambar versi ponsel dilakukan dengan widget test pada ukuran 393x852 dp, DPR 2,75.

## 2. Baseline (sebelum)

![before](../screenshots/before-profile.png)

Daftar masalah lengkap: [`performance-findings.md`](performance-findings.md).

## 3. Optimasi yang diterapkan (7 dari 8 teknik)

| # | Teknik | Implementasi | Alasan |
|---|---|---|---|
| 1 | Lazy list | `ListView.builder` + `itemExtent` | Hanya item terlihat yang dibangun; tinggi tetap → tidak perlu mengukur child |
| 2 | Pagination | 20 item/halaman, dimuat 200 px sebelum ujung, guard `isLoading`/`hasMore` | Tidak memuat 1000 item di awal; tidak ada request ganda |
| 3 | Isolasi rebuild | `LiveClock` sendiri + `RepaintBoundary` | Tick jam tidak menyentuh list |
| 4 | Riverpod `select` | `favoritesProvider.select((s) => s.contains(id))` | Tap favorit hanya me-rebuild 1 tile |
| 5 | `const` + ekstrak widget | `CatalogTile`, `CatalogThumbnail`, `_LoadingFooter` | Subtree statis tidak dibuat ulang |
| 6 | Optimasi gambar | `cacheWidth`/`memCacheWidth` = lebar layout x DPR, `CachedNetworkImage` + shimmer untuk gambar jaringan | Memori decode sesuai ukuran tampil |
| 7 | Caching | `CatalogRepository` stale-while-revalidate + `RetryInterceptor` Dio (1 s, 2 s, 5 s) | Data cache tampil instan, jaringan sementara gagal diulang |
| – | dispose() | Timer & `ScrollController` dilepas di `dispose()` | Mencegah kebocoran |

## 4. Hasil verifikasi (sesudah)

![after](../screenshots/after-profile.png)
![ringkas](../screenshots/perbandingan-ringkas.png)

### Timeline (run 2, file di `docs/profiling/`)
| Metrik | Muat: Sebelum | Muat: Sesudah | Scroll: Sebelum | Scroll: Sesudah |
|---|---|---|---|---|
| Jumlah frame | 104 | **20** | 90 | 87 |
| Build rata-rata (ms) | 0,50 | 0,54 | 0,47 | 0,58 |
| Build p90 (ms) | 0,58 | 0,69 | 0,60 | 0,79 |
| Build terburuk (ms) | 7,53 | **2,93** | 1,92 | **1,00** |
| Raster terburuk (ms) | 5,74 | **4,82** | 1,47 | 2,21 |
| Frame melewati budget | 0 | 0 | 0 | 0 |
| GC new-gen | 12 | **0** | 2 | **0** |
| GC old-gen | 0 | 0 | 2 | **0** |

Run 1 (dicatat dari konsol, file tertimpa oleh run 2): muat awal *Sebelum* worst build **12,54 ms**, worst raster **18,74 ms** dengan **1 frame raster melewati budget 16,67 ms**; *Sesudah* worst build 3,87 ms, worst raster 6,29 ms, 0 frame melewati budget.

### Test penghitung (widget test)
| Metrik | Sebelum | Sesudah |
|---|---|---|
| Request API saat halaman dibuka | 11 (1000 item) | **1 (20 item)** |
| Rebuild tile per tick jam | 4 | **0** |
| Rebuild tile per tap favorit | 4 | **1** |
| Timer aktif setelah navigasi 5x | 5 (bocor) | **0** |
| Memori decode per gambar – ponsel 393 dp, DPR 2,75 | 6,83 MB | **2,74 MB (−60%)** |
| Memori decode per gambar – desktop (benchmark) | 6,83 MB | 6,42 MB (−6%) |

## 5. Interpretasi jujur

- Perbaikan paling nyata ada pada **fase muat awal**: jumlah frame 104 → 20, frame terburuk turun 2,5–3x, dan alokasi memori (GC new-gen 12 → 0) hilang karena hanya 20 item yang dibuat.
- Pada **fase scroll di desktop**, semua frame (sebelum maupun sesudah) jauh di bawah budget 16,67 ms. Rata-rata build versi *Sesudah* sedikit lebih tinggi (0,58 vs 0,47 ms) karena tile dibangun saat scroll dan pagination memuat halaman baru. Selisih ini sekitar 0,1 ms, jauh di bawah budget, sehingga tidak dianggap regresi. Di perangkat Android kelas bawah selisih rebuild & alokasi akan lebih terasa.
- Optimasi gambar hampir tidak berpengaruh di desktop (lebar jendela mendekati lebar asli gambar), tetapi **−60%** di ukuran ponsel. Ini menunjukkan pentingnya mengukur di perangkat target.
- Bukti rebuild dan kebocoran timer bersifat deterministik (test), sehingga tidak dipengaruhi variasi hardware.

## 6. Hasil analisis dan test

```text
$ flutter analyze
No issues found!

$ flutter test
00:03 +14: All tests passed!
```
