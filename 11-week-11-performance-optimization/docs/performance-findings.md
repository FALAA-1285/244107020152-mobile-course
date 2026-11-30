# Temuan Performa (Baseline) – Minggu 11

Aplikasi: `Source Code/perf_catalog`, tab **Sebelum** (`lib/features/catalog/before/before_catalog_page.dart`).
Baseline diukur dengan `flutter drive --profile -d windows` (timeline) dan widget test penghitung build.

| ID | Masalah | Lokasi | Bukti | Kategori |
|---|---|---|---|---|
| P-01 | Semua 1000 item dimuat (11 request) dan 1000 widget dibuat sebelum list tampil | `_loadAll()` + `ListView(children: ...)` | Test `Sebelum: memuat 1000 item (11 request)`; timeline muat awal 104 frame, 12 GC new-gen, worst build 7,53 ms (run 1: 12,54 ms, raster 18,74 ms, 1 frame melewati budget) | Jaringan / CPU |
| P-02 | Jam memanggil `setState` di level halaman tiap detik → semua tile terlihat ikut rebuild | `Timer.periodic` di `_BeforeCatalogPageState` | Test: **4 rebuild tile per tick** (layar uji 800x600) | CPU / Build |
| P-03 | Tap favorit menyimpan state di halaman → semua tile terlihat rebuild | `_favorites` + `setState` | Test: **4 rebuild tile per tap** | CPU / Build |
| P-04 | Sorting 1000 item di dalam `build()` pada setiap rebuild (tiap detik) | `[...items]..sort(...)` | Kode; dijalankan ulang setiap tick | CPU |
| P-05 | Gambar 1600x1067 di-decode ukuran penuh | `Image.asset` tanpa `cacheWidth` | ImageCache: **6,83 MB per gambar** (ponsel & desktop) | Memori / Gambar |
| P-06 | `Timer.periodic` tidak di-cancel di `dispose()` → State tidak pernah dilepas | `initState` tanpa `dispose` | Test navigasi 5x: **5 timer masih aktif** | Memori (leak) |
| P-07 | Tidak ada `const` sehingga subtree statis selalu dibuat ulang | seluruh file baseline | `// ignore_for_file: prefer_const_*` | CPU / Build |

Temuan tambahan saat mengoptimasi (ditemukan oleh test):
| ID | Masalah | Bukti | Perbaikan |
|---|---|---|---|
| P-08 | `itemExtent` 196 lebih kecil dari tinggi tile sebenarnya (12 + 120 + 72 = 204) | Widget test: `A RenderFlex overflowed by 8.0 pixels on the bottom` | Konstanta `catalogTileExtent = 12 + catalogThumbnailHeight + 72` |
| P-09 | Judul AppBar `Row` overflow 35 px di layar sempit/teks besar | Test memori ponsel: `A RenderFlex overflowed by 35 pixels on the right` | `Flexible` + `TextOverflow.ellipsis` |
