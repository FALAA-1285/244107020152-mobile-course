import 'package:flutter/material.dart';

import '../build_info.dart';
import '../domain/is_valid_task_title.dart';
import '../domain/task_service.dart';
import '../monitoring/monitoring_service.dart';

/// Halaman daftar tugas. Service diberikan lewat konstruktor sehingga test
/// dapat memberikan fake repository tanpa API sungguhan.
class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key, required this.service, this.monitoring});

  final TaskService service;

  /// Null → monitoring lokal (dipakai test widget lama).
  final MonitoringService? monitoring;

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final _titleController = TextEditingController();
  late Future<List<String>> _tasks;
  late final MonitoringService _monitoring =
      widget.monitoring ?? LocalMonitoringService();
  String? _inputError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tasks = _load();
  }

  /// Kegagalan memuat dicatat sebagai error non-fatal (tanpa data pengguna).
  Future<List<String>> _load() =>
      widget.service.loadTasks().catchError((Object e, StackTrace s) {
        _monitoring.recordError(e, s);
        throw e;
      });

  Future<void> _sendBetaFeedback() async {
    await _monitoring.logEvent('beta_feedback_sent', {'screen_name': 'home'});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Terima kasih, feedback beta tercatat.')),
    );
  }

  Future<void> _sendTestError() async {
    await _monitoring.recordError(
      StateError('Uji error non-fatal (sengaja, build ${BuildInfo.env})'),
      StackTrace.current,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error uji non-fatal dikirim.')),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  // Closure setState harus bertubuh blok: versi panah `() => _tasks = ...`
  // mengembalikan Future dan memicu assertion (lihat test regresi).
  void _reload() {
    setState(() {
      _tasks = _load();
    });
  }

  Future<void> _save() async {
    final error = validateTaskTitle(_titleController.text);
    if (error != null) {
      setState(() => _inputError = error);
      return;
    }
    setState(() {
      _inputError = null;
      _saving = true;
    });
    var saved = false;
    try {
      // Hanya operasi simpan yang dibungkus try; error UI lain tidak boleh
      // tertukar menjadi pesan "gagal menyimpan".
      await widget.service.addTask(_titleController.text);
      saved = true;
    } catch (e, s) {
      await _monitoring.recordError(e, s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan tugas, coba lagi.')),
        );
      }
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      _titleController.clear();
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar tugas'),
        actions: [
          IconButton(
            key: const Key('beta-feedback-button'),
            tooltip: 'Kirim feedback beta',
            icon: const Icon(Icons.feedback_outlined),
            onPressed: _sendBetaFeedback,
          ),
          // Tombol uji Crashlytics hanya ada di build non-produksi.
          if (BuildInfo.env != 'production')
            IconButton(
              key: const Key('test-error-button'),
              tooltip: 'Uji error non-fatal',
              icon: const Icon(Icons.bug_report_outlined),
              onPressed: _sendTestError,
            ),
          IconButton(
            key: const Key('build-info-button'),
            tooltip: 'Info build',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Info build'),
                content: Text(
                  'Versi: ${BuildInfo.appVersion}\n'
                  'Lingkungan: ${BuildInfo.env}\n'
                  'Commit: ${BuildInfo.shortSha}\n'
                  'Monitoring: ${_monitoring.backend}',
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('task-title-field'),
                    controller: _titleController,
                    onSubmitted: (_) => _save(),
                    decoration: InputDecoration(
                      labelText: 'Judul tugas',
                      errorText: _inputError,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: FilledButton(
                    key: const Key('save-task-button'),
                    onPressed: _saving ? null : _save,
                    child: const Text('Simpan'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<String>>(
              future: _tasks,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(key: Key('tasks-loading')),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Gagal memuat tugas.'),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          key: const Key('retry-button'),
                          onPressed: _reload,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  );
                }
                final tasks = snapshot.data ?? const [];
                if (tasks.isEmpty) {
                  return const Center(child: Text('Belum ada tugas.'));
                }
                return ListView.builder(
                  key: const Key('task-list'),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) => ListTile(
                    leading: const Icon(Icons.check_box_outline_blank),
                    title: Text(tasks[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
