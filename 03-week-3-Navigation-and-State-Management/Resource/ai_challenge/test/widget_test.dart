import 'package:ai_challenge/main.dart';
import 'package:ai_challenge/stats_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedStats extends StatsNotifier {
  @override
  Future<List<StatData>> fetchStatsData() async => [
    StatData('Total Pengguna', '1,250'),
    StatData('Pendapatan', 'Rp 15.000.000'),
    StatData('Rating Rata-rata', '4.8/5.0'),
  ];
}

void main() {
  testWidgets('StatsPage menampilkan loading lalu 3 item statistik', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [statsProvider.overrideWith(_FixedStats.new)],
        child: const MyApp(),
      ),
    );
    expect(find.text('Memuat data statistik...'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(3));
    expect(find.text('Total Pengguna'), findsOneWidget);
  });
}
