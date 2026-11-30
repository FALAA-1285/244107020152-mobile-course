// flutter test screenshot_test --update-goldens \
//   --dart-define=BUILD_SHA=<commit> --dart-define=APP_ENV=ci
import 'package:ci_cd_lab/data/in_memory_task_repository.dart';
import 'package:ci_cd_lab/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_helper.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('03 info build', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      TestingLabApp(repository: InMemoryTaskRepository()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('build-info-button')));
    await tester.pumpAndSettle();
    await capture(tester, '03-info-build-di-aplikasi.png');
  });
}
