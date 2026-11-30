import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../data/catalog_item.dart';

/// Gambar di-decode sesuai ukuran tampil (lebar layout x devicePixelRatio),
/// bukan ukuran asli file, sehingga memori gambar jauh lebih kecil.
class CatalogThumbnail extends StatelessWidget {
  const CatalogThumbnail({super.key, required this.item, this.height = 120});

  final CatalogItem item;
  final double height;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final cacheWidth = (constraints.maxWidth * dpr).round();
        if (item.isAsset) {
          return Image.asset(
            item.assetPath,
            height: height,
            width: double.infinity,
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
            gaplessPlayback: true,
          );
        }
        return CachedNetworkImage(
          imageUrl: item.imageUrl,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          memCacheWidth: cacheWidth,
          fadeInDuration: const Duration(milliseconds: 200),
          placeholder: (context, _) => _ShimmerBox(height: height),
          errorWidget: (context, _, _) => SizedBox(
            height: height,
            child: const Center(child: Icon(Icons.broken_image_outlined)),
          ),
        );
      },
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHighest,
      highlightColor: scheme.surface,
      child: Container(height: height, color: Colors.white),
    );
  }
}
