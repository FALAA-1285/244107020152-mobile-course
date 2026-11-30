import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_monitor/domain/task_service.dart';
import 'package:release_monitor/monitoring/analytics_guard.dart';
import 'package:release_monitor/monitoring/bootstrap.dart';
import 'package:release_monitor/monitoring/monitoring_service.dart';
import 'package:release_monitor/ui/task_list_page.dart';

import 'fake_task_repository.dart';

void main() {
  group('AnalyticsGuard', () {
    test('event beta_feedback_sent dengan screen_name lolos apa adanya', () {
      final safe = AnalyticsGuard.sanitize('beta_feedback_sent', {
        'screen_name': 'home',
      });
      expect(safe.parameters, {'screen_name': 'home'});
    });

    test('parameter sensitif dan nilai mirip data pribadi dibuang', () {
      final safe = AnalyticsGuard.sanitize('login_attempt', {
        'email': 'mhs@kampus.ac.id',
        'access_token': 'abc',
        'nim': '2441070201',
        'note': 'hubungi mhs@kampus.ac.id',
        'ref': '081234567890',
        'screen_name': 'login',
        'attempt': 2,
      });
      expect(safe.parameters, {'screen_name': 'login', 'attempt': 2});
    });

    test('regresi: screen_name tidak dianggap sensitif, name/user_id iya', () {
      expect(AnalyticsGuard.isSensitiveKey('screen_name'), isFalse);
      expect(AnalyticsGuard.isSensitiveKey('name'), isTrue);
      expect(AnalyticsGuard.isSensitiveKey('user_id'), isTrue);
      expect(AnalyticsGuard.isSensitiveKey('fcm_token'), isTrue);
    });

    test('nama event tidak valid ditolak', () {
      expect(
        () => AnalyticsGuard.sanitize('1-bad name', const {}),
        throwsArgumentError,
      );
      expect(
        () => AnalyticsGuard.sanitize('a' * 41, const {}),
        throwsArgumentError,
      );
    });
  });

  group('installErrorHandlers', () {
    test('FlutterError dan error async dikirim sebagai crash fatal', () {
      final originalFlutter = FlutterError.onError;
      final originalPlatform = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = originalFlutter;
        PlatformDispatcher.instance.onError = originalPlatform;
      });
      final monitoring = LocalMonitoringService();
      installErrorHandlers(monitoring);

      FlutterError.onError!(
        FlutterErrorDetails(exception: StateError('ui rusak')),
      );
      final handled = PlatformDispatcher.instance.onError!(
        ArgumentError('async rusak'),
        StackTrace.empty,
      );

      expect(handled, isTrue);
      expect(monitoring.errors, ['FATAL: StateError', 'FATAL: ArgumentError']);
    });
  });

  group('TaskListPage + monitoring', () {
    Future<LocalMonitoringService> pump(
      WidgetTester tester,
      FakeTaskRepository repo,
    ) async {
      final monitoring = LocalMonitoringService();
      await tester.pumpWidget(
        MaterialApp(
          home: TaskListPage(
            service: TaskService(repo),
            monitoring: monitoring,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return monitoring;
    }

    testWidgets('feedback beta mencatat event non-sensitif', (tester) async {
      final monitoring = await pump(tester, FakeTaskRepository());
      await tester.tap(find.byKey(const Key('beta-feedback-button')));
      await tester.pump();

      expect(monitoring.events, ['beta_feedback_sent {screen_name: home}']);
      expect(
        find.text('Terima kasih, feedback beta tercatat.'),
        findsOneWidget,
      );
    });

    testWidgets('tombol uji mengirim error non-fatal', (tester) async {
      final monitoring = await pump(tester, FakeTaskRepository());
      await tester.tap(find.byKey(const Key('test-error-button')));
      await tester.pump();

      expect(monitoring.errors, ['non-fatal: StateError']);
    });

    testWidgets('gagal memuat tugas dicatat sebagai error non-fatal', (
      tester,
    ) async {
      final monitoring = await pump(
        tester,
        FakeTaskRepository(error: Exception('server down')),
      );
      expect(monitoring.errors, ['non-fatal: _Exception']);
      expect(find.text('Gagal memuat tugas.'), findsOneWidget);
    });

    testWidgets('info build menampilkan backend monitoring', (tester) async {
      await pump(tester, FakeTaskRepository());
      await tester.tap(find.byKey(const Key('build-info-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Monitoring: lokal'), findsOneWidget);
    });
  });
}
