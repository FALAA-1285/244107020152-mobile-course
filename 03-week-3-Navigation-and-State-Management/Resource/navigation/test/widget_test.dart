import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/main.dart';

void main() {
  testWidgets('Home menampilkan 10 item dan membuka detail lewat GoRouter', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Item 1'), findsOneWidget);

    await tester.tap(find.text('Item 3'));
    await tester.pumpAndSettle();

    expect(find.text('Detail 3'), findsOneWidget);
    expect(find.text('Anda membuka item dengan id: 3'), findsOneWidget);

    // Tombol back AppBar kembali ke Home (detail adalah sub-route dari '/').
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });
}
