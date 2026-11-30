import 'dart:convert';

import 'package:campus_ai_chat/features/chat/data/api_key_store.dart';
import 'package:campus_ai_chat/features/chat/data/gemini_chat_service.dart';
import 'package:campus_ai_chat/features/chat/domain/ai_chat_service.dart';
import 'package:campus_ai_chat/features/chat/domain/chat_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _sse(String text) =>
    'data: ${jsonEncode({
      'candidates': [
        {
          'content': {
            'role': 'model',
            'parts': [
              {'text': text},
            ],
          },
        },
      ],
    })}\r\n\r\n';

const _history = [ChatMessage(role: ChatRole.user, text: 'Kapan UTS?')];

void main() {
  test('mengirim key lewat header dan menggabungkan potongan SSE', () async {
    late http.BaseRequest captured;
    late String sentBody;
    final client = MockClient.streaming((request, body) async {
      captured = request;
      sentBody = await body.bytesToString();
      return http.StreamedResponse(
        Stream.fromIterable([
          utf8.encode(_sse('UTS dimulai ')),
          utf8.encode(_sse('minggu depan.')),
        ]),
        200,
      );
    });
    final service = GeminiChatService(
      keyStore: InMemoryApiKeyStore('TEST_KEY_PLACEHOLDER'),
      client: client,
    );

    final chunks = await service.streamReply(_history).toList();

    expect(chunks.join(), 'UTS dimulai minggu depan.');
    expect(captured.headers['x-goog-api-key'], 'TEST_KEY_PLACEHOLDER');
    expect(captured.url.queryParameters.containsKey('key'), isFalse);
    expect(captured.url.path, contains(':streamGenerateContent'));
    final body = jsonDecode(sentBody) as Map<String, dynamic>;
    expect(body['system_instruction'], isNotNull);
    expect((body['contents'] as List).single['role'], 'user');
  });

  test('tanpa API key melempar missingKey tanpa request jaringan', () async {
    var called = false;
    final service = GeminiChatService(
      keyStore: InMemoryApiKeyStore(),
      client: MockClient((_) async {
        called = true;
        return http.Response('', 200);
      }),
    );

    await expectLater(
      service.streamReply(_history).toList(),
      throwsA(
        isA<AiException>().having(
          (e) => e.type,
          'type',
          AiErrorType.missingKey,
        ),
      ),
    );
    expect(called, isFalse);
  });

  test('status 429 dipetakan menjadi error kuota', () async {
    final service = GeminiChatService(
      keyStore: InMemoryApiKeyStore('k'),
      client: MockClient((_) async => http.Response('{"error":{}}', 429)),
    );
    await expectLater(
      service.streamReply(_history).toList(),
      throwsA(
        isA<AiException>().having((e) => e.type, 'type', AiErrorType.quota),
      ),
    );
  });

  test('riwayat dipotong sesuai historyLimit untuk menghemat token', () {
    final service = GeminiChatService(
      keyStore: InMemoryApiKeyStore('k'),
      historyLimit: 2,
    );
    final history = [
      for (var i = 0; i < 5; i++) ChatMessage(role: ChatRole.user, text: 'q$i'),
    ];
    final contents = service.buildBody(history)['contents'] as List;
    expect(contents, hasLength(2));
    expect(contents.last['parts'][0]['text'], 'q4');
  });

  group('parseSseLine', () {
    test('baris non-data diabaikan', () {
      expect(parseSseLine(''), isNull);
      expect(parseSseLine(': keep-alive'), isNull);
    });

    test('prompt diblokir melempar AiException blocked', () {
      expect(
        () => parseSseLine('data: {"promptFeedback":{"blockReason":"SAFETY"}}'),
        throwsA(isA<AiException>()),
      );
    });
  });
}
