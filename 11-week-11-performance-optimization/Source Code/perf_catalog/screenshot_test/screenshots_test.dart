import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perf_catalog/core/perf_stats.dart';
import 'package:perf_catalog/data/catalog_api.dart';
import 'package:perf_catalog/features/catalog/providers.dart';
import 'package:perf_catalog/main.dart';

import 'screenshot_helper.dart';

/// Decode semua gambar yang sedang tampil (decode asli butuh runAsync).
Future<void> _precacheVisibleImages(WidgetTester tester) async {
  final elements = find.byType(Image).evaluate().toList();
  await tester.runAsync(() async {
    for (final element in elements) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, int tab) async {
  usePhoneSize(tester);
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
  await _precacheVisibleImages(tester);
}

void main() {
  setUpAll(loadAppFonts);
  tearDown(PerfStats.reset);

  testWidgets('01 halaman sebelum', (tester) async {
    await _open(tester, 0);
    await capture(tester, '01-halaman-sebelum.png');
    PerfStats.reset();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('02 halaman sesudah', (tester) async {
    await _open(tester, 1);
    await tester.tap(find.byKey(const Key('after-fav-2')));
    await tester.pump();
    await capture(tester, '02-halaman-sesudah.png');
  });

  testWidgets('03 pagination footer', (tester) async {
    await _open(tester, 1);
    await tester.drag(
      find.byKey(const Key('after-list')),
      const Offset(0, -3600),
    );
    await tester.pump();
    await _precacheVisibleImages(tester);
    await capture(tester, '03-pagination-halaman-berikutnya.png');
  });
}
