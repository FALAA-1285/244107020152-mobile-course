import 'package:campus_ai_chat/core/daily_quota.dart';
import 'package:campus_ai_chat/features/chat/data/api_key_store.dart';
import 'package:campus_ai_chat/features/chat/data/offline_faq_service.dart';
import 'package:campus_ai_chat/features/chat/domain/ai_chat_service.dart';
import 'package:campus_ai_chat/features/chat/domain/chat_message.dart';
import 'package:campus_ai_chat/features/chat/presentation/chat_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

ProviderContainer _container(AiChatService ai, {DailyQuota? quota}) {
  final container = ProviderContainer(
    overrides: [
      apiKeyStoreProvider.overrideWithValue(InMemoryApiKeyStore('k')),
      aiChatServiceProvider.overrideWithValue(ai),
      offlineChatServiceProvider.overrideWithValue(const OfflineFaqService()),
      if (quota != null) dailyQuotaProvider.overrideWithValue(quota),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('streaming menggabungkan potongan menjadi satu jawaban AI', () async {
    final container = _container(FakeAiChatService());
    await container.read(chatControllerProvider.notifier).send('Halo');

    final state = container.read(chatControllerProvider);
    expect(state.isStreaming, isFalse);
    expect(state.messages, hasLength(2));
    expect(state.messages.last.text, 'Halo, ini jawaban AI.');
    expect(state.messages.last.source, ReplySource.ai);
    expect(state.lastError, isNull);
  });

  test('data pribadi disamarkan sebelum dikirim ke AI', () async {
    final ai = FakeAiChatService();
    final container = _container(ai);
    await container
        .read(chatControllerProvider.notifier)
        .send('NIK saya 3507123456789012, kapan KRS?');

    final sent = ai.receivedHistories.single.last.text;
    expect(sent, 'NIK saya [NIK], kapan KRS?');
    expect(container.read(chatControllerProvider).lastRedacted, isTrue);
  });

  test('error AI memakai jawaban FAQ offline dan menyimpan error', () async {
    final container = _container(
      FakeAiChatService(
        chunks: const [],
        error: const AiException(AiErrorType.server, '503'),
      ),
    );
    await container.read(chatControllerProvider.notifier).send('jadwal UTS?');

    final state = container.read(chatControllerProvider);
    expect(state.isStreaming, isFalse);
    expect(state.lastError?.type, AiErrorType.server);
    expect(state.messages.last.source, ReplySource.offline);
    expect(state.messages.last.text, contains('UTS'));
  });

  test('kuota habis tidak memanggil AI sama sekali', () async {
    final ai = FakeAiChatService();
    final container = _container(
      ai,
      quota: DailyQuota(limit: 0, clock: () => DateTime(2026, 11, 30)),
    );
    await container.read(chatControllerProvider.notifier).send('krs?');

    expect(ai.receivedHistories, isEmpty);
    expect(
      container.read(chatControllerProvider).lastError?.type,
      AiErrorType.quota,
    );
  });

  test('mode offline menjawab dari FAQ tanpa memanggil AI', () async {
    final ai = FakeAiChatService();
    final container = _container(ai);
    final controller = container.read(chatControllerProvider.notifier);
    controller.setOfflineMode(true);
    await controller.send('Bagaimana login wifi?');

    expect(ai.receivedHistories, isEmpty);
    final last = container.read(chatControllerProvider).messages.last;
    expect(last.source, ReplySource.offline);
    expect(last.text, contains('Wi-Fi'));
  });

  test('pesan kosong diabaikan', () async {
    final container = _container(FakeAiChatService());
    await container.read(chatControllerProvider.notifier).send('   ');
    expect(container.read(chatControllerProvider).messages, isEmpty);
  });
}
