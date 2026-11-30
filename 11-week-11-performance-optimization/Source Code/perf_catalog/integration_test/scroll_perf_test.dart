// Benchmark profiling sebelum vs sesudah optimasi.
//
// flutter drive --profile -d windows \
//   --driver=test_driver/perf_driver.dart \
//   --target=integration_test/scroll_perf_test.dart
//
// Hasil ringkasan timeline ditulis ke build/<reportKey>.timeline_summary.json
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:perf_catalog/core/perf_stats.dart';
import 'package:perf_catalog/data/catalog_api.dart';
import 'package:perf_catalog/features/catalog/providers.dart';
import 'package:perf_catalog/main.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  for (final (name, tab) in [('before', 0), ('after', 1)]) {
    testWidgets('profil $name', (tester) async {
      // 1. Waktu muat awal sampai list tampil.
      await binding.traceAction(() async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              catalogApiProvider.overrideWithValue(
                FakeCatalogApi(latency: const Duration(milliseconds: 50)),
              ),
            ],
            child: PerfCatalogApp(initialTab: tab),
          ),
        );
        await tester.pumpAndSettle();
      }, reportKey: '${name}_load');

      final list = find.byKey(Key('$name-list'));
      expect(list, findsOneWidget);

      // Memori gambar yang sudah di-decode (ImageCache) setelah layar tampil.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      final imageCache = PaintingBinding.instance.imageCache;
      binding.reportData ??= <String, dynamic>{};
      binding.reportData!['${name}_metrics'] = {
        'image_cache_bytes': imageCache.currentSizeBytes,
        'image_cache_count': imageCache.currentSize,
      };

      // 2. Scroll cepat (fling) beberapa kali + jam berjalan.
      await binding.traceAction(() async {
        for (var i = 0; i < 6; i++) {
          await tester.fling(list, const Offset(0, -1500), 3000);
          await tester.pumpAndSettle();
        }
        for (var i = 0; i < 3; i++) {
          await tester.fling(list, const Offset(0, 1500), 3000);
          await tester.pumpAndSettle();
        }
      }, reportKey: '${name}_scroll');

      PerfStats.reset();
      imageCache.clear();
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
