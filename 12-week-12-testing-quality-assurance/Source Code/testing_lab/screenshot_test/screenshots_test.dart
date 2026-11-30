import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/data/in_memory_task_repository.dart';
import 'package:testing_lab/main.dart';

import '../test/fake_task_repository.dart';
import 'screenshot_helper.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('01 tampilan awal', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      TestingLabApp(repository: InMemoryTaskRepository()),
    );
    await tester.pumpAndSettle();
    await capture(tester, '01-tampilan-awal.png');
  });

  testWidgets('02 input tidak valid', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      TestingLabApp(repository: InMemoryTaskRepository()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task-title-field')), '   ');
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();
    await capture(tester, '02-input-tidak-valid.png');
  });

  testWidgets('03 tugas berhasil ditambah', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      TestingLabApp(repository: InMemoryTaskRepository()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Baca materi',
    );
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();
    await capture(tester, '03-tugas-berhasil-ditambah.png');
  });

  testWidgets('04 error memuat', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      TestingLabApp(
        repository: FakeTaskRepository(error: Exception('server down')),
      ),
    );
    await tester.pumpAndSettle();
    await capture(tester, '04-error-memuat.png');
  });
}
