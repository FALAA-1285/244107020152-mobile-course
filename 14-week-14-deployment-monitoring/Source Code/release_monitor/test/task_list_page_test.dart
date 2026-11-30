import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_monitor/domain/task_service.dart';
import 'package:release_monitor/ui/task_list_page.dart';

import 'fake_task_repository.dart';

Widget _page(FakeTaskRepository repo) =>
    MaterialApp(home: TaskListPage(service: TaskService(repo)));

void main() {
  testWidgets('menampilkan judul halaman dan tugas awal', (tester) async {
    await tester.pumpWidget(_page(FakeTaskRepository(tasks: ['Tugas lama'])));
    await tester.pumpAndSettle();

    expect(find.text('Daftar tugas'), findsOneWidget);
    expect(find.text('Tugas lama'), findsOneWidget);
  });

  testWidgets('menampilkan indikator loading selama data dimuat', (
    tester,
  ) async {
    final gate = Completer<void>();
    await tester.pumpWidget(_page(FakeTaskRepository(gate: gate)));

    expect(find.byKey(const Key('tasks-loading')), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tasks-loading')), findsNothing);
  });

  testWidgets('menampilkan pesan saat data kosong', (tester) async {
    await tester.pumpWidget(_page(FakeTaskRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada tugas.'), findsOneWidget);
  });

  testWidgets('input tidak valid menampilkan pesan dan tidak menyimpan', (
    tester,
  ) async {
    final repo = FakeTaskRepository();
    await tester.pumpWidget(_page(repo));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('task-title-field')), '   ');
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pump();

    expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);
    expect(repo.tasks, isEmpty);
  });

  testWidgets('pengguna dapat menambahkan tugas', (tester) async {
    await tester.pumpWidget(_page(FakeTaskRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Baca materi',
    );
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();

    expect(find.text('Baca materi'), findsOneWidget);
    expect(find.text('Belum ada tugas.'), findsNothing);
  });

  // Regresi: setelah simpan BERHASIL, SnackBar gagal tidak boleh muncul.
  // Bug: `_reload() => setState(() => _tasks = ...)` membuat closure setState
  // mengembalikan Future → assertion dilempar → tertangkap catch → SnackBar.
  testWidgets('simpan berhasil tidak menampilkan pesan gagal', (tester) async {
    await tester.pumpWidget(_page(FakeTaskRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('task-title-field')), 'Tugas');
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();

    expect(find.text('Gagal menyimpan tugas, coba lagi.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('error memuat menampilkan tombol coba lagi yang berfungsi', (
    tester,
  ) async {
    final repo = FakeTaskRepository(error: Exception('server down'));
    await tester.pumpWidget(_page(repo));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat tugas.'), findsOneWidget);

    repo.error = null;
    repo.tasks.add('Pulih kembali');
    await tester.tap(find.byKey(const Key('retry-button')));
    await tester.pumpAndSettle();

    expect(find.text('Pulih kembali'), findsOneWidget);
    expect(repo.getCalls, 2);
  });

  testWidgets('error saat menyimpan menampilkan SnackBar', (tester) async {
    await tester.pumpWidget(
      _page(FakeTaskRepository(addError: Exception('disk full'))),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('task-title-field')), 'Tugas');
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pump();

    expect(find.text('Gagal menyimpan tugas, coba lagi.'), findsOneWidget);
  });

  testWidgets('dialog info build menampilkan versi dan commit', (tester) async {
    await tester.pumpWidget(_page(FakeTaskRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('build-info-button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Versi: 1.2.0+3'), findsOneWidget);
    // Tanpa --dart-define, nilai default dipakai.
    expect(find.textContaining('Commit: local'), findsOneWidget);
  });
}
