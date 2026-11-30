import 'package:flutter_test/flutter_test.dart';
import 'package:release_monitor/domain/task_service.dart';

import 'fake_task_repository.dart';

void main() {
  group('TaskService', () {
    test('meneruskan data dari repository', () async {
      final service = TaskService(FakeTaskRepository(tasks: ['Baca materi']));
      expect(await service.loadTasks(), ['Baca materi']);
    });

    test('error repository diteruskan, bukan diubah menjadi list kosong', () {
      final service = TaskService(
        FakeTaskRepository(error: Exception('server down')),
      );
      expect(service.loadTasks(), throwsA(isA<Exception>()));
    });

    test('menyimpan judul yang sudah di-trim', () async {
      final repo = FakeTaskRepository();
      await TaskService(repo).addTask('  Baca materi  ');
      expect(repo.tasks, ['Baca materi']);
    });

    test('judul tidak valid ditolak dan tidak disimpan', () async {
      final repo = FakeTaskRepository();
      await expectLater(
        TaskService(repo).addTask('   '),
        throwsA(isA<InvalidTaskTitleException>()),
      );
      expect(repo.tasks, isEmpty);
    });
  });
}
