/// Kontrak kecil sumber data tugas. Pengujian memakai fake, aplikasi
/// memakai implementasi in-memory (bisa diganti SQLite/API tanpa mengubah UI).
abstract interface class TaskRepository {
  Future<List<String>> getTasks();
  Future<void> addTask(String title);
}
