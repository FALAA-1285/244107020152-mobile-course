import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:release_monitor/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pengguna dapat menambahkan tugas', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    // Data awal dari repository in-memory aplikasi asli.
    expect(find.text('Kerjakan codelab minggu 12'), findsOneWidget);

    // Kasus tidak valid dulu: form menolak judul kosong.
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();
    expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);

    // Alur sukses.
    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Baca materi',
    );
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();

    expect(find.text('Baca materi'), findsOneWidget);
    expect(find.text('Judul tugas tidak boleh kosong'), findsNothing);
  });
}
