import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perf_catalog/core/perf_stats.dart';
import 'package:perf_catalog/data/catalog_api.dart';
import 'package:perf_catalog/features/catalog/providers.dart';
import 'package:perf_catalog/main.dart';

/// Membuka aplikasi pada tab tertentu dengan API lokal tanpa latensi.
Future<FakeCatalogApi> _open(WidgetTester tester, int tab) async {
  final api = FakeCatalogApi(latency: Duration.zero);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [catalogApiProvider.overrideWithValue(api)],
      child: PerfCatalogApp(initialTab: tab),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

/// Halaman Sebelum sengaja membocorkan Timer; batalkan sebelum test selesai
/// agar flutter_test tidak gagal karena "A Timer is still pending".
Future<void> _closeLeakyApp(WidgetTester tester) async {
  PerfStats.reset();
  await tester.pumpWidget(const SizedBox.shrink());
}

void main() {
  setUp(PerfStats.reset);

  testWidgets('Sebelum: memuat 1000 item (11 request) sebelum tampil', (
    tester,
  ) async {
    final api = await _open(tester, 0);
    expect(api.calls, 11); // 10 halaman isi + 1 halaman kosong (penanda habis)
    await _closeLeakyApp(tester);
  });

  testWidgets('Sesudah: hanya memuat halaman pertama (20 item)', (
    tester,
  ) async {
    final api = await _open(tester, 1);
    expect(api.calls, 1);
  });

  testWidgets('Sebelum: tick jam me-rebuild semua tile yang terlihat', (
    tester,
  ) async {
    await _open(tester, 0);
    PerfStats.beforeTileBuilds = 0;
    await tester.pump(const Duration(seconds: 1));
    expect(PerfStats.beforeTileBuilds, greaterThan(0));
    debugPrint('before: rebuild per tick = ${PerfStats.beforeTileBuilds}');
    await _closeLeakyApp(tester);
  });

  testWidgets('Sesudah: tick jam tidak me-rebuild tile sama sekali', (
    tester,
  ) async {
    await _open(tester, 1);
    PerfStats.afterTileBuilds = 0;
    await tester.pump(const Duration(seconds: 1));
    expect(PerfStats.afterTileBuilds, 0);
  });

  testWidgets('Sebelum: tap favorit me-rebuild semua tile yang terlihat', (
    tester,
  ) async {
    await _open(tester, 0);
    PerfStats.beforeTileBuilds = 0;
    await tester.tap(find.byKey(const Key('before-fav-1')));
    await tester.pump();
    expect(PerfStats.beforeTileBuilds, greaterThan(1));
    debugPrint('before: rebuild per tap = ${PerfStats.beforeTileBuilds}');
    await _closeLeakyApp(tester);
  });

  testWidgets('Sesudah: tap favorit hanya me-rebuild 1 tile', (tester) async {
    await _open(tester, 1);
    PerfStats.afterTileBuilds = 0;
    await tester.tap(find.byKey(const Key('after-fav-1')));
    await tester.pump();
    expect(PerfStats.afterTileBuilds, 1);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('Navigasi 5x: timer halaman Sebelum bocor, Sesudah tidak', (
    tester,
  ) async {
    await _open(tester, 1);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Sebelum'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sesudah'));
      await tester.pumpAndSettle();
    }
    // Setiap kunjungan ke halaman Sebelum meninggalkan Timer.periodic aktif.
    final leaked = PerfStats.leakedTimers.where((t) => t.isActive).length;
    expect(leaked, 5);
    // LiveClock membatalkan timernya; jika tidak, flutter_test akan gagal
    // dengan "A Timer is still pending" setelah tree di-dispose.
    await _closeLeakyApp(tester);
  });
}
