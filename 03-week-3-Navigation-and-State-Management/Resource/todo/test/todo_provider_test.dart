import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo/providers/todo_provider.dart';

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  test('add, toggle, remove membuat list baru (immutable)', () async {
    await container.read(todoListProvider.future);
    final notifier = container.read(todoListProvider.notifier);

    await notifier.add('A');
    final afterAdd = container.read(todoListProvider).value!;
    await notifier.add('B');
    expect(container.read(todoListProvider).value!.map((t) => t.title), [
      'A',
      'B',
    ]);
    expect(afterAdd, hasLength(1)); // list lama tidak ikut berubah

    await notifier.toggleTodo(container.read(todoListProvider).value!.first);
    expect(container.read(todoListProvider).value!.first.done, isTrue);

    await notifier.removeTodo(container.read(todoListProvider).value!.last);
    expect(container.read(todoListProvider).value!.map((t) => t.title), ['A']);
  });

  test('provider turunan memisahkan tugas selesai dan belum', () async {
    await container.read(todoListProvider.future);
    final notifier = container.read(todoListProvider.notifier);
    await notifier.add('Belajar Riverpod');
    await notifier.add('Kerjakan codelab');
    await notifier.toggleTodo(container.read(todoListProvider).value!.first);

    expect(container.read(completedTodosProvider).value!.map((t) => t.title), [
      'Belajar Riverpod',
    ]);
    expect(
      container.read(uncompletedTodosProvider).value!.map((t) => t.title),
      ['Kerjakan codelab'],
    );
  });
}
