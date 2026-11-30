import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/announcement_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingRepository implements AnnouncementRepository {
  @override
  Future<({List<Announcement> announcements, Failure? failure})>
  getAnnouncements() async =>
      (announcements: const <Announcement>[], failure: null);

  @override
  Future<({Announcement? announcement, Failure? failure})>
  getAnnouncementDetail(String id) async => (
    announcement: null,
    failure: const LocalFailure('Gagal memuat detail pengumuman'),
  );
}

Future<void> _open(
  WidgetTester tester,
  String id, {
  AnnouncementRepository? repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (repository != null)
          announcementRepositoryProvider.overrideWithValue(repository),
      ],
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

  testWidgets('failure repository tampil sebagai pesan, bukan exception', (
    tester,
  ) async {
    await _open(tester, '3', repository: _FailingRepository());
    expect(find.text('Gagal memuat detail pengumuman'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
  });
}
