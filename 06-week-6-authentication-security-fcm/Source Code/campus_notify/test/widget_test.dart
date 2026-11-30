import 'package:campus_notify/pages/announcement_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('halaman pengumuman menampilkan id dari deep link', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AnnouncementPage(id: '3')));
    expect(find.text('Pengumuman'), findsOneWidget);
    expect(find.text('Pengumuman ID: 3'), findsOneWidget);
  });
}
