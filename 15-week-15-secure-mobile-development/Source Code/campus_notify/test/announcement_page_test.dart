import 'package:campus_notify/features/announcements/presentation/pages/announcement_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _open(WidgetTester tester, String id) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(home: AnnouncementPage(id: id)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('halaman pengumuman menampilkan id dan detail lewat use case', (
    tester,
  ) async {
    await _open(tester, '3');
    expect(find.text('Pengumuman ID: 3'), findsOneWidget);
    expect(find.text('Detail Pengumuman #3'), findsOneWidget);
    expect(
      find.text('Rincian pengumuman jadwal kuliah untuk ID 3.'),
      findsOneWidget,
    );
  });

  testWidgets('id kosong menampilkan pesan Failure, bukan exception mentah', (
    tester,
  ) async {
    await _open(tester, '');
    expect(find.text('ID pengumuman tidak boleh kosong'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
  });
}
