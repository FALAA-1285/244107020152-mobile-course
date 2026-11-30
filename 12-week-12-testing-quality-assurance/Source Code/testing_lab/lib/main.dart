import 'package:flutter/material.dart';

import 'data/in_memory_task_repository.dart';
import 'domain/task_repository.dart';
import 'domain/task_service.dart';
import 'ui/task_list_page.dart';

void main() {
  runApp(TestingLabApp(repository: InMemoryTaskRepository()));
}

class TestingLabApp extends StatelessWidget {
  const TestingLabApp({super.key, required this.repository});

  final TaskRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Testing Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      home: TaskListPage(service: TaskService(repository)),
    );
  }
}
