import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/perf_stats.dart';
import '../../../data/catalog_item.dart';
import '../providers.dart';
import 'catalog_thumbnail.dart';

/// Tinggi tetap → ListView dapat memakai `itemExtent` tanpa mengukur child.
/// = margin vertikal (2 x 6) + thumbnail (120) + ListTile dua baris (72).
const catalogThumbnailHeight = 120.0;
const catalogTileExtent = 12 + catalogThumbnailHeight + 72;

class CatalogTile extends ConsumerWidget {
  const CatalogTile({super.key, required this.item});

  final CatalogItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    PerfStats.afterTileBuilds++;
    // select: tile hanya rebuild jika status favorit item INI berubah.
    final favorite = ref.watch(
      favoritesProvider.select((favs) => favs.contains(item.id)),
    );
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CatalogThumbnail(item: item, height: catalogThumbnailHeight),
          ListTile(
            title: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(item.category),
            trailing: IconButton(
              key: Key('after-fav-${item.id}'),
              icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
              onPressed: () =>
                  ref.read(favoritesProvider.notifier).toggle(item.id),
            ),
          ),
        ],
      ),
    );
  }
}
