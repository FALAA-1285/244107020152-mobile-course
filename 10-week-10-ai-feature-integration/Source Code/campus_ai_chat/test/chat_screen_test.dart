import 'package:campus_ai_chat/features/chat/data/api_key_store.dart';
import 'package:campus_ai_chat/features/chat/data/offline_faq_service.dart';
import 'package:campus_ai_chat/features/chat/domain/ai_chat_service.dart';
import 'package:campus_ai_chat/features/chat/presentation/chat_controller.dart';
import 'package:campus_ai_chat/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

Widget _app(AiChatService ai) => ProviderScope(
  overrides: [
    apiKeyStoreProvider.overrideWithValue(InMemoryApiKeyStore('k')),
    aiChatServiceProvider.overrideWithValue(ai),
    offlineChatServiceProvider.overrideWithValue(const OfflineFaqService()),
  ],
  child: const CampusAiChatApp(),
);

void main() {
  testWidgets('mengirim pertanyaan menampilkan jawaban streaming', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeAiChatService()));
    expect(find.textContaining('Tanyakan jadwal'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chat-input')), 'Halo');
    await tester.tap(find.byKey(const Key('send-button')));
    await tester.pumpAndSettle();

    expect(find.text('Halo'), findsOneWidget);
    expect(find.text('Halo, ini jawaban AI.'), findsOneWidget);
    expect(find.text('AI · Gemini'), findsOneWidget);
  });

  testWidgets('error AI menampilkan dialog fallback dan bisa pindah offline', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        FakeAiChatService(
          chunks: const [],
          error: const AiException(AiErrorType.network),
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('chat-input')), 'Kapan KRS?');
    await tester.tap(find.byKey(const Key('send-button')));
    await tester.pumpAndSettle();

    expect(find.text('Layanan AI Sibuk'), findsOneWidget);
    await tester.tap(find.text('Gunakan mode offline'));
    await tester.pumpAndSettle();

    expect(find.text('Layanan AI Sibuk'), findsNothing);
    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    expect(find.text('FAQ offline'), findsOneWidget);
  });
}
