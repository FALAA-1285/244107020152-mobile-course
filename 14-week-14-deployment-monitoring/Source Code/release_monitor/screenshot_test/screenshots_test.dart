// flutter test screenshot_test --update-goldens \
//   --dart-define=APP_ENV=beta --dart-define=BUILD_SHA=<commit>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_monitor/data/in_memory_task_repository.dart';
import 'package:release_monitor/main.dart';
import 'package:release_monitor/monitoring/monitoring_service.dart';

import 'screenshot_helper.dart';

Future<void> _open(WidgetTester tester) async {
  usePhoneSize(tester);
  await tester.pumpWidget(
    ReleaseMonitorApp(
      repository: InMemoryTaskRepository(),
      monitoring: LocalMonitoringService(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('01 feedback beta', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('beta-feedback-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await capture(tester, '01-feedback-beta-tercatat.png');
  });

  testWidgets('02 uji error non-fatal', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('test-error-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await capture(tester, '02-uji-error-non-fatal.png');
  });

  testWidgets('03 info build kandidat beta', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('build-info-button')));
    await tester.pumpAndSettle();
    await capture(tester, '03-info-build-kandidat-beta.png');
  });
}
