import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:responsive_dashboard/main.dart';

void _setScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Dashboard satu kolom di layar sempit', (tester) async {
    _setScreen(tester, const Size(400, 800));
    await tester.pumpWidget(const AcademicOverviewApp());

    final cards = find.byType(InfoCard);
    expect(cards, findsNWidgets(4));
    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));

    expect(first.width, lessThan(kWideBreakpoint));
    // Satu kolom: kartu kedua berada tepat di bawah kartu pertama.
    expect(second.left, first.left);
    expect(second.top, greaterThan(first.top));
  });

  testWidgets('Dashboard dua kolom di layar lebar', (tester) async {
    _setScreen(tester, const Size(1200, 800));
    await tester.pumpWidget(const AcademicOverviewApp());

    final cards = find.byType(InfoCard);
    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));

    expect(first.width, greaterThan(500));
    // Dua kolom: kartu kedua sebaris di kanan kartu pertama.
    expect(second.top, first.top);
    expect(second.left, greaterThan(first.left));
  });

  testWidgets('Toggle tema mengubah aplikasi ke mode gelap', (tester) async {
    await tester.pumpWidget(const AcademicOverviewApp());
    Brightness brightness() =>
        Theme.of(tester.element(find.text('Academic Overview'))).brightness;

    expect(brightness(), Brightness.light);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
  });

  testWidgets('Informasi penting memiliki label aksesibilitas', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const AcademicOverviewApp());
    // Label digabung dengan teks anak, jadi dicocokkan sebagai awalan.
    expect(
      find.bySemanticsLabel(RegExp('^Indeks Prestasi Kumulatif 3.85')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('^Toggle tema gelap')), findsOneWidget);
    semantics.dispose();
  });
}
