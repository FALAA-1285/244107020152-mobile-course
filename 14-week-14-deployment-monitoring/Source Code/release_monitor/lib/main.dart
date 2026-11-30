import 'package:flutter/material.dart';

import 'data/in_memory_task_repository.dart';
import 'domain/task_repository.dart';
import 'domain/task_service.dart';
import 'monitoring/bootstrap.dart';
import 'monitoring/monitoring_service.dart';
import 'ui/task_list_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 1. Firebase dulu, 2. baru pasang handler error (urutan wajib).
  final monitoring = await initMonitoring();
  installErrorHandlers(monitoring);
  runApp(
    ReleaseMonitorApp(
      repository: InMemoryTaskRepository(),
      monitoring: monitoring,
    ),
  );
}

class ReleaseMonitorApp extends StatelessWidget {
  const ReleaseMonitorApp({
    super.key,
    required this.repository,
    required this.monitoring,
  });

  final TaskRepository repository;
  final MonitoringService monitoring;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Release Monitor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      home: TaskListPage(
        service: TaskService(repository),
        monitoring: monitoring,
      ),
    );
  }
}
