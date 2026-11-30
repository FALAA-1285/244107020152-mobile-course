// Baseline sengaja tanpa `const` agar perbandingan sebelum/sesudah terlihat.
// ignore_for_file: prefer_const_constructors, prefer_const_constructors_in_immutables, prefer_const_literals_to_create_immutables
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/perf_stats.dart';
import '../../../data/catalog_item.dart';
import '../providers.dart';

/// BASELINE (SENGAJA TIDAK OPTIMAL) untuk pengukuran "sebelum".
///
/// Masalah yang sengaja dibiarkan:
/// 1. Semua 1000 item dimuat dan dibangun sekaligus (`ListView(children:)`).
/// 2. Jam berjalan memanggil `setState` di level halaman setiap detik
///    sehingga seluruh list ikut rebuild.
/// 3. Favorit disimpan di state halaman: tap satu item = rebuild semua item.
/// 4. Sorting dilakukan di dalam `build()` setiap rebuild.
/// 5. Gambar 1600x1067 di-decode ukuran penuh (tanpa `cacheWidth`).
/// 6. Timer tidak pernah di-cancel di `dispose()` (kebocoran memori).
class BeforeCatalogPage extends ConsumerStatefulWidget {
  const BeforeCatalogPage({super.key});

  @override
  ConsumerState<BeforeCatalogPage> createState() => _BeforeCatalogPageState();
}

class _BeforeCatalogPageState extends ConsumerState<BeforeCatalogPage> {
  List<CatalogItem>? _items;
  final Set<int> _favorites = {};
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadAll();
    final timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    PerfStats.leakedTimers.add(timer); // tidak di-cancel di dispose()
  }

  Future<void> _loadAll() async {
    final repo = ref.read(catalogRepositoryProvider);
    final all = <CatalogItem>[];
    for (var page = 1; ; page++) {
      final items = await repo.getPage(page, limit: 100);
      if (items.isEmpty) break;
      all.addAll(items);
      if (items.length < 100) break;
    }
    if (mounted) setState(() => _items = all);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final time =
        '${_now.hour.toString().padLeft(2, '0')}:'
        '${_now.minute.toString().padLeft(2, '0')}:'
        '${_now.second.toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: Text('Sebelum · $time')),
      body: items == null
          ? Center(child: CircularProgressIndicator())
          : ListView(
              key: Key('before-list'),
              children: ([...items]..sort((a, b) => a.id.compareTo(b.id)))
                  .map(
                    (item) => _BeforeTile(
                      item: item,
                      favorite: _favorites.contains(item.id),
                      onFavorite: () => setState(() {
                        _favorites.contains(item.id)
                            ? _favorites.remove(item.id)
                            : _favorites.add(item.id);
                      }),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class _BeforeTile extends StatelessWidget {
  _BeforeTile({
    required this.item,
    required this.favorite,
    required this.onFavorite,
  });

  final CatalogItem item;
  final bool favorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    PerfStats.beforeTileBuilds++;
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            item.assetPath,
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          ListTile(
            title: Text(item.title, maxLines: 1),
            subtitle: Text(item.category),
            trailing: IconButton(
              key: Key('before-fav-${item.id}'),
              icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
              onPressed: onFavorite,
            ),
          ),
        ],
      ),
    );
  }
}
