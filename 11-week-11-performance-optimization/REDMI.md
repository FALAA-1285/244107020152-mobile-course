# Optimasi Performa (Performance Optimization)
Tujuan pembelajaran
Setelah menyelesaikan codelab ini, mahasiswa mampu:
1. melakukan profiling CPU dan memori dengan DevTools/timeline;
2. mengurangi rebuild yang tidak perlu;
3. menerapkan lazy loading, pagination, dan optimasi gambar;
4. menerapkan caching dan strategi offline-first;
5. menemukan dan memperbaiki bottleneck performa.

---
### Konsep

#### Pipeline rendering
Setiap frame dikerjakan oleh dua thread: **UI thread** (build, layout, paint → layer tree) dan **raster thread** (layer tree → piksel di GPU). Budget per frame:

| Refresh rate | Budget per frame |
|---|---|
| 60 FPS | 16,67 ms |
| 120 FPS | 8,33 ms |

Frame yang melewati budget terlihat sebagai *jank* (patah-patah) dan ditandai merah di DevTools.

#### Kategori optimasi
| Kategori | Gejala | Teknik |
|---|---|---|
| CPU / Build | Frame UI tinggi, rebuild berlebihan | `const`, ekstrak widget, `select`, `RepaintBoundary` |
| Memori | Memori naik terus, GC sering | `dispose()`, lazy list, batasi cache |
| Jaringan | Loading lama, request berulang | Pagination, cache, retry, field minimal |
| Gambar | Raster tinggi, memori gambar besar | `cacheWidth`/`memCacheWidth`, placeholder, cache gambar |

#### Strategi caching
| Strategi | Cara kerja | Cocok untuk |
|---|---|---|
| Cache-First | Pakai cache bila ada, jaringan bila tidak | Data jarang berubah |
| Network-First | Jaringan dulu, cache saat offline | Data harus terbaru |
| Stale-While-Revalidate | Tampilkan cache lalu perbarui di background | Feed/katalog (**dipakai di praktikum**) |
| Cache-Only | Hanya cache | Mode offline |

---
### Praktikum
Project `Source Code/perf_catalog` memiliki dua tab dengan data yang sama:
- **Sebelum** – baseline yang *sengaja* tidak optimal (`before/before_catalog_page.dart`);
- **Sesudah** – versi teroptimasi (`after/after_catalog_page.dart`).

```text
lib/
├── main.dart                         # tab Sebelum / Sesudah, USE_REMOTE untuk Dio
├── core/perf_stats.dart              # penghitung build & timer (untuk test)
├── data/
│   ├── catalog_api.dart              # FakeCatalogApi (1000 item) + DioCatalogApi
│   ├── catalog_repository.dart       # stale-while-revalidate
│   └── retry_interceptor.dart        # retry 1 s / 2 s / 5 s
└── features/catalog/
    ├── providers.dart                # pagination + favorit
    ├── before/before_catalog_page.dart
    ├── after/after_catalog_page.dart
    └── widgets/ (catalog_tile, catalog_thumbnail, live_clock)
integration_test/scroll_perf_test.dart  # benchmark profile mode
test_driver/perf_driver.dart            # tulis ringkasan timeline
```

#### Praktikum 1 – Profiling (DevTools / timeline)
```bash
flutter run --profile                  # lalu buka DevTools tab Performance & Memory
flutter drive --profile -d windows --driver=test_driver/perf_driver.dart --target=integration_test/scroll_perf_test.dart
```
Langkah profiling: jalankan mode profile → rekam saat membuka halaman → rekam saat scroll cepat → catat frame build/raster terburuk → periksa GC & memori → ulangi setelah optimasi. `traceAction` merekam data timeline yang sama dengan tab Performance DevTools lalu menyimpannya ke `build/*.timeline_summary.json` (disalin ke `docs/profiling/`).

Baseline (Sebelum):

![alt text](screenshots/before-profile.png)

#### Praktikum 2 – Mengurangi rebuild
| Penyebab rebuild | Teknik yang diterapkan |
|---|---|
| `setState` jam di level halaman | `LiveClock` terpisah + `RepaintBoundary` |
| State favorit di halaman | `favoritesProvider` + `ref.watch(...select(...))` |
| Widget dibuat ulang tiap build | `const` constructor + ekstrak `CatalogTile`/`CatalogThumbnail` |
| Callback/objek baru setiap build | Callback memanggil notifier, bukan `setState` halaman |

```dart
// CatalogTile: hanya rebuild jika status favorit item INI berubah
final favorite = ref.watch(
  favoritesProvider.select((favs) => favs.contains(item.id)),
);
```

#### Praktikum 3 – Lazy loading, pagination, gambar
```dart
ListView.builder(
  controller: _controller,          // loadNext() saat 200 px sebelum ujung
  itemExtent: catalogTileExtent,    // 12 + 120 + 72 = 204
  itemCount: state.items.length + (showFooter ? 1 : 0),
  itemBuilder: (context, index) => index >= state.items.length
      ? const _LoadingFooter()
      : CatalogTile(key: ValueKey(state.items[index].id), item: state.items[index]),
);
```
```dart
// Decode sesuai ukuran tampil, bukan 1600x1067 asli
Image.asset(item.assetPath, cacheWidth: (constraints.maxWidth * dpr).round());
CachedNetworkImage(imageUrl: url, memCacheWidth: cacheWidth,
    fadeInDuration: const Duration(milliseconds: 200),
    placeholder: (_, _) => Shimmer.fromColors(...));
```

#### Praktikum 4 – Caching
- `CatalogRepository`: cache segar (< 5 menit) dipakai tanpa request; cache basi dikembalikan langsung lalu diperbarui di background, tanpa revalidate ganda.
- `DioCatalogApi`: `baseUrl` JSONPlaceholder, `connectTimeout` 10 s, `receiveTimeout` 15 s, query `_page`/`_limit` (field minimal), `RetryInterceptor` hanya untuk timeout/koneksi/5xx.

#### Hasil Run
| Sebelum | Sesudah | Pagination (item 18–21) |
|---|---|---|
| ![alt text](screenshots/01-halaman-sebelum.png) | ![alt text](screenshots/02-halaman-sesudah.png) | ![alt text](screenshots/03-pagination-halaman-berikutnya.png) |

Profil sesudah optimasi:

![alt text](screenshots/after-profile.png)

Ringkasan perbandingan:

![alt text](screenshots/perbandingan-ringkas.png)

> Grafik profil dibuat dari data timeline asli hasil `flutter drive --profile` (lihat `docs/profiling/`). Screenshot halaman dirender dari widget aplikasi melalui `screenshot_test/`.

---
### Langkah Kerja dan Hasil
1. **Baseline profiling** → `screenshots/before-profile.png`.
2. **Identifikasi masalah** (7 temuan + 2 temuan tambahan dari test) → [`docs/performance-findings.md`](docs/performance-findings.md).
3. **Terapkan optimasi** → 7 dari 8 teknik (lihat tabel di laporan).
4. **Verifikasi** → `screenshots/after-profile.png`, [`docs/performance-report.md`](docs/performance-report.md).
5. **Memory profiling 5x navigasi + `dispose()`** → test navigasi 5x: halaman Sebelum meninggalkan 5 timer aktif, halaman Sesudah 0.

| Metrik | Sebelum | Sesudah |
|---|---|---|
| Frame sampai list tampil | 104 | **20** |
| Frame build terburuk saat muat | 7,53 ms (run 1: 12,54 ms) | **2,93 ms** (run 1: 3,87 ms) |
| Frame raster melewati budget saat muat (run 1) | 1 | **0** |
| GC new-gen saat muat | 12 | **0** |
| Request saat halaman dibuka | 11 (1000 item) | **1 (20 item)** |
| Rebuild tile per tick jam / per tap favorit | 4 / 4 | **0 / 1** |
| Memori decode per gambar (ponsel) | 6,83 MB | **2,74 MB (−60%)** |
| Timer bocor setelah 5x navigasi | 5 | **0** |

Catatan jujur: saat **scroll di desktop**, kedua versi sama-sama jauh di bawah budget 16,67 ms (build rata-rata 0,47 vs 0,58 ms), sehingga perbedaannya tidak signifikan di perangkat ini.

#### Hasil Testing
```text
PS ...\11-week-11-performance-optimization\Source Code\perf_catalog> flutter analyze
Analyzing perf_catalog...
No issues found!

PS ...\11-week-11-performance-optimization\Source Code\perf_catalog> flutter test
00:00 +0: CatalogRepository (stale-while-revalidate) cache segar dipakai tanpa request kedua
00:00 +1: CatalogRepository (stale-while-revalidate) cache basi dikembalikan langsung lalu diperbarui di background
00:00 +2: CatalogPager (pagination) memuat 20 item per halaman dan berhenti saat data habis
00:00 +3: CatalogPager (pagination) loadNext bersamaan tidak membuat request ganda
00:00 +4: RetryInterceptor.shouldRetry mengulang timeout, connection error, dan 5xx
00:00 +5: RetryInterceptor.shouldRetry tidak mengulang 4xx dan request yang dibatalkan
00:00 +6: cacheWidth mengurangi memori decode gambar di ponsel
memori/gambar: sebelum 6.83 MB, sesudah 2.74 MB (-60%)
00:01 +7: Sebelum: memuat 1000 item (11 request) sebelum tampil
00:02 +8: Sesudah: hanya memuat halaman pertama (20 item)
00:02 +9: Sebelum: tick jam me-rebuild semua tile yang terlihat
before: rebuild per tick = 4
00:02 +10: Sesudah: tick jam tidak me-rebuild tile sama sekali
00:02 +11: Sebelum: tap favorit me-rebuild semua tile yang terlihat
before: rebuild per tap = 4
00:02 +12: Sesudah: tap favorit hanya me-rebuild 1 tile
00:03 +13: Navigasi 5x: timer halaman Sebelum bocor, Sesudah tidak
00:03 +14: All tests passed!

PS ...\perf_catalog> flutter drive --profile -d windows --driver=test_driver/perf_driver.dart --target=integration_test/scroll_perf_test.dart
00:34 +3: All tests passed!
```

---
### Verifikasi Penggunaan AI
AI membantu menyusun kerangka pagination, interceptor, dan benchmark. Semua klaim diverifikasi dengan profiling dan test nyata:
- [x] Profiling before/after dilakukan pada build profile, bukan debug.
- [x] Frame terburuk saat muat turun, tidak ada frame yang melewati budget setelah optimasi.
- [x] Memori tidak menumpuk: timer dilepas, GC new-gen saat muat 12 → 0.
- [x] Dua bug pada kode hasil AI ditemukan lewat test: `itemExtent` salah hitung (overflow 8 px) dan judul AppBar overflow 35 px.
- [x] Klaim "optimasi gambar menghemat memori" hanya berlaku di layar ponsel (−60%); di desktop hanya −6%. Ini dicatat apa adanya.

---
### Tugas
1. Minimal 3 teknik optimasi → 7 teknik diterapkan. ✔
2. `docs/performance-report.md`: baseline, temuan + screenshot before/after, optimasi + alasan, verifikasi. ✔
3. `flutter analyze` dan `flutter test` bersih. ✔
4. Folder `11-week-11-performance-optimization/` berisi `Source Code/` (lib/), `docs/`, `REDMI.md`, `screenshots/`. ✔

#### Cara Menjalankan
```bash
cd "11-week-11-performance-optimization/Source Code/perf_catalog"
flutter pub get
flutter run --profile                              # data lokal (default)
flutter run --profile --dart-define=USE_REMOTE=true  # JSONPlaceholder + gambar jaringan
flutter test
flutter drive --profile -d windows --driver=test_driver/perf_driver.dart --target=integration_test/scroll_perf_test.dart
```

---
### Refleksi
**1. Optimasi mana yang memberi dampak terbesar?**
Kombinasi lazy list + pagination. Halaman tidak lagi memuat 1000 item dan membuat 1000 widget sebelum tampil: jumlah frame sampai list muncul turun dari 104 ke 20, frame terburuk turun 2,5–3x, dan GC saat muat hilang. Untuk ponsel, `cacheWidth` juga berdampak besar karena memori decode per gambar turun 60%.

**2. Bagaimana memastikan perbaikan bukan efek placebo?**
Setiap klaim punya angka yang bisa diulang: timeline mode profile dijalankan dua kali dengan skenario yang sama, dan perilaku deterministik (jumlah rebuild, jumlah request, timer bocor, memori gambar) dikunci dengan test. Saya juga mencatat hasil yang *tidak* membaik (scroll di desktop) agar tidak menyimpulkan berlebihan.

**3. Trade-off apa yang muncul?**
Pagination menambah state (`isLoading`, `hasMore`, error per halaman) dan sedikit kerja saat scroll (build rata-rata naik ~0,1 ms). `itemExtent` membuat layout lebih cepat tetapi tinggi tile harus konsisten, dan terbukti mudah salah hitung. Cache SWR bisa menampilkan data basi sesaat.

**4. Kapan optimasi prematur sebaiknya dihindari?**
Saat belum ada bukti masalah dari profiling di perangkat target. Di desktop, versi baseline pun sudah jauh di bawah budget saat scroll, jadi mengoptimasi scroll di sana tidak bernilai. Optimasi sebaiknya dimulai dari temuan terukur (frame merah, memori naik, request berlebih), bukan dari dugaan.
