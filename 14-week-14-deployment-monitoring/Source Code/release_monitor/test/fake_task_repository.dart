import 'dart:async';

import 'package:release_monitor/domain/task_repository.dart';

/// Fake yang perilakunya dikendalikan test: data sukses, error, atau
/// respons yang ditahan (untuk menguji indikator loading).
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({
    List<String> tasks = const [],
    this.error,
    this.addError,
    this.gate,
  }) : tasks = [...tasks];

  final List<String> tasks;
  Exception? error;
  final Exception? addError;
  final Completer<void>? gate;
  int getCalls = 0;

  @override
  Future<List<String>> getTasks() async {
    getCalls++;
    if (gate != null) await gate!.future;
    final e = error;
    if (e != null) throw e;
    return List.unmodifiable(tasks);
  }

  @override
  Future<void> addTask(String title) async {
    final e = addError;
    if (e != null) throw e;
    tasks.add(title);
  }
}
