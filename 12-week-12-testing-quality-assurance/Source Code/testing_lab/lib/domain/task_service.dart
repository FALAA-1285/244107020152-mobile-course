import 'is_valid_task_title.dart';
import 'task_repository.dart';

class InvalidTaskTitleException implements Exception {
  const InvalidTaskTitleException(this.message);

  final String message;

  @override
  String toString() => 'InvalidTaskTitleException: $message';
}

class TaskService {
  TaskService(this._repository);

  final TaskRepository _repository;

  Future<List<String>> loadTasks() => _repository.getTasks();

  /// Memvalidasi lalu menyimpan judul yang sudah di-trim.
  /// Error repository diteruskan apa adanya (tidak diubah jadi list kosong).
  Future<void> addTask(String rawTitle) async {
    final error = validateTaskTitle(rawTitle);
    if (error != null) throw InvalidTaskTitleException(error);
    await _repository.addTask(rawTitle.trim());
  }
}
