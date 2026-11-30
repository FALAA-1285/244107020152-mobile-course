import 'dart:async';

import 'package:campus_ai_chat/features/chat/data/api_key_store.dart';
import 'package:campus_ai_chat/features/chat/data/offline_faq_service.dart';
import 'package:campus_ai_chat/features/chat/domain/ai_chat_service.dart';
import 'package:campus_ai_chat/features/chat/domain/chat_message.dart';
import 'package:campus_ai_chat/features/chat/presentation/chat_controller.dart';
import 'package:campus_ai_chat/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_helper.dart';

/// Layanan demo untuk screenshot: jawaban tetap (bukan respons Gemini asli),
/// bisa ditahan di tengah streaming lewat [hold].
class _DemoAi implements AiChatService {
  _DemoAi({this.hold, this.error});

  final Completer<void>? hold;
  final AiException? error;

  @override
  Stream<String> streamReply(List<ChatMessage> history) async* {
    if (error != null) throw error!;
    final q = history.last.text.toLowerCase();
    if (q.contains('krs')) {
      yield 'KRS diisi melalui SIAKAD pada minggu pertama semester. ';
      yield 'Konsultasikan rencana studi dengan dosen PA sebelum mengunci KRS.';
      return;
    }
    if (hold != null) await hold!.future;
    yield 'Baik, data pribadi sudah disamarkan. Silakan ajukan pertanyaan akademik.';
  }
}

Future<void> _open(WidgetTester tester, AiChatService ai, {String? key}) async {
  usePhoneSize(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiKeyStoreProvider.overrideWithValue(InMemoryApiKeyStore(key)),
        aiChatServiceProvider.overrideWithValue(ai),
        offlineChatServiceProvider.overrideWithValue(const OfflineFaqService()),
      ],
      child: const CampusAiChatApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _send(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('chat-input')), text);
  await tester.tap(find.byKey(const Key('send-button')));
  await tester.pump();
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('01 chat kosong', (tester) async {
    await _open(tester, _DemoAi());
    await capture(tester, '01-chat-kosong.png');
  });

  testWidgets('02 streaming + redaksi', (tester) async {
    final hold = Completer<void>();
    await _open(tester, _DemoAi(hold: hold));
    await _send(tester, 'Bagaimana cara mengisi KRS?');
    await tester.pumpAndSettle();
    await _send(tester, 'NIK saya 3507123456789012, HP 081234567890');
    await capture(tester, '02-streaming-dan-redaksi.png');
    hold.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('03 dialog fallback', (tester) async {
    await _open(
      tester,
      _DemoAi(error: const AiException(AiErrorType.server, '503')),
    );
    await _send(tester, 'Kapan jadwal UTS?');
    await tester.pumpAndSettle();
    await capture(tester, '03-dialog-fallback.png');
  });

  testWidgets('04 mode offline', (tester) async {
    await _open(tester, _DemoAi());
    await tester.tap(find.byIcon(Icons.cloud_done));
    await tester.pumpAndSettle();
    await _send(tester, 'Kapan jadwal UTS?');
    await tester.pumpAndSettle();
    await _send(tester, 'Bagaimana login wifi kampus?');
    await tester.pumpAndSettle();
    await capture(tester, '04-mode-offline.png');
  });

  testWidgets('05 dialog api key', (tester) async {
    await _open(tester, _DemoAi(), key: 'DUMMY-KEY-abcd');
    await tester.tap(find.byIcon(Icons.key));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('api-key-field')), 'rahasia');
    await capture(tester, '05-dialog-api-key.png');
  });
}
