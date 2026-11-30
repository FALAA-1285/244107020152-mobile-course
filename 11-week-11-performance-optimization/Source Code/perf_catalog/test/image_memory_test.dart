import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perf_catalog/core/perf_stats.dart';
import 'package:perf_catalog/data/catalog_api.dart';
import 'package:perf_catalog/features/catalog/providers.dart';
import 'package:perf_catalog/main.dart';

/// Mengukur memori gambar ter-decode (ImageCache) per gambar pada layar
/// ponsel 393 x 852 dp dengan devicePixelRatio 2,75.
Future<double> _bytesPerImage(WidgetTester tester, int tab) async {
  tester.view.devicePixelRatio = 2.75;
  tester.view.physicalSize = const Size(393, 852) * 2.75;
  addTearDown(tester.view.reset);
  final cache = PaintingBinding.instance.imageCache..clear();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catalogApiProvider.overrideWithValue(
          FakeCatalogApi(latency: Duration.zero),
        ),
      ],
      child: PerfCatalogApp(initialTab: tab),
    ),
  );
  await tester.pumpAndSettle();
  final elements = find.byType(Image).evaluate().toList();
  await tester.runAsync(() async {
    for (final e in elements) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  final perImage = cache.currentSizeBytes / cache.currentSize;
  PerfStats.reset();
  await tester.pumpWidget(const SizedBox.shrink());
  return perImage;
}

void main() {
  testWidgets('cacheWidth mengurangi memori decode gambar di ponsel', (
    tester,
  ) async {
    final before = await _bytesPerImage(tester, 0);
    final after = await _bytesPerImage(tester, 1);
    debugPrint(
      'memori/gambar: sebelum ${(before / 1e6).toStringAsFixed(2)} MB, '
      'sesudah ${(after / 1e6).toStringAsFixed(2)} MB '
      '(-${((1 - after / before) * 100).toStringAsFixed(0)}%)',
    );
    // 1600x1067 RGBA = 6,83 MB; lebar tampil ~1015 px → jauh lebih kecil.
    expect(after, lessThan(before * 0.5));
  });
}
