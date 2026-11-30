import '../domain/task_repository.dart';

class InMemoryTaskRepository implements TaskRepository {
  InMemoryTaskRepository([List<String>? seed])
    : _tasks = [
        ...(seed ?? const ['Kerjakan codelab minggu 12']),
      ];

  final List<String> _tasks;

  @override
  Future<List<String>> getTasks() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_tasks);
  }

  @override
  Future<void> addTask(String title) async => _tasks.add(title);
}
