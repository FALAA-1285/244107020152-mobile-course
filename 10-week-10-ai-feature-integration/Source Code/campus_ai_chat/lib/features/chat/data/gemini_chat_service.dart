import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/ai_chat_service.dart';
import '../domain/api_key_store.dart';
import '../domain/chat_message.dart';

/// Model dapat diganti saat build: --dart-define=GEMINI_MODEL=...
const geminiModel = String.fromEnvironment(
  'GEMINI_MODEL',
  defaultValue: 'gemini-2.5-flash',
);

const systemPrompt =
    'Kamu adalah asisten akademik kampus untuk mahasiswa. Jawab dalam bahasa '
    'Indonesia, singkat (maksimal 5 kalimat), dan sopan. Jika pertanyaan di '
    'luar urusan akademik/kampus, tolak dengan halus. Jangan meminta atau '
    'mengulang data pribadi (NIK, nomor telepon, alamat). Jika tidak yakin, '
    'katakan tidak tahu dan sarankan menghubungi bagian akademik.';

/// Layanan Gemini (REST streamGenerateContent + Server-Sent Events).
///
/// API key dikirim lewat header `x-goog-api-key`, bukan query string, agar
/// tidak tercatat di log URL.
class GeminiChatService implements AiChatService {
  GeminiChatService({
    required this.keyStore,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
    this.historyLimit = 10,
  }) : _client = client ?? http.Client();

  final ApiKeyStore keyStore;
  final http.Client _client;
  final Duration timeout;

  /// Hanya N pesan terakhir yang dikirim untuk menghemat token (biaya).
  final int historyLimit;

  static Uri endpoint(String model) => Uri.https(
    'generativelanguage.googleapis.com',
    '/v1beta/models/$model:streamGenerateContent',
    {'alt': 'sse'},
  );

  Map<String, Object?> buildBody(List<ChatMessage> history) {
    final recent = history
        .where((m) => !m.isError && m.text.trim().isNotEmpty)
        .toList();
    final trimmed = recent.length > historyLimit
        ? recent.sublist(recent.length - historyLimit)
        : recent;
    return {
      'system_instruction': {
        'parts': [
          {'text': systemPrompt},
        ],
      },
      'contents': [
        for (final m in trimmed)
          {
            'role': m.role == ChatRole.user ? 'user' : 'model',
            'parts': [
              {'text': m.text},
            ],
          },
      ],
      'generationConfig': {'temperature': 0.4, 'maxOutputTokens': 512},
    };
  }

  @override
  Stream<String> streamReply(List<ChatMessage> history) async* {
    final key = (await keyStore.read())?.trim() ?? '';
    if (key.isEmpty) throw const AiException(AiErrorType.missingKey);

    final request = http.Request('POST', endpoint(geminiModel))
      ..headers.addAll({
        'Content-Type': 'application/json',
        'x-goog-api-key': key,
      })
      ..body = jsonEncode(buildBody(history));

    final http.StreamedResponse response;
    try {
      response = await _client.send(request).timeout(timeout);
    } on TimeoutException {
      throw const AiException(AiErrorType.network, 'timeout');
    } on http.ClientException catch (e) {
      throw AiException(AiErrorType.network, e.message);
    }

    if (response.statusCode != 200) {
      await response.stream.drain<void>();
      throw AiException(
        _mapStatus(response.statusCode),
        '${response.statusCode}',
      );
    }

    yield* response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .map(parseSseLine)
        .where((chunk) => chunk != null && chunk.isNotEmpty)
        .cast<String>()
        .timeout(timeout);
  }

  static AiErrorType _mapStatus(int status) => switch (status) {
    400 || 401 || 403 => AiErrorType.invalidKey,
    429 => AiErrorType.quota,
    _ => AiErrorType.server,
  };
}

/// Mengambil teks dari satu baris SSE `data: {...}` Gemini.
/// Baris lain (kosong/komentar) menghasilkan `null`.
String? parseSseLine(String line) {
  if (!line.startsWith('data:')) return null;
  final payload = line.substring(5).trim();
  if (payload.isEmpty || payload == '[DONE]') return null;
  final json = jsonDecode(payload);
  if (json is! Map<String, dynamic>) return null;
  final candidates = json['candidates'];
  if (candidates is! List || candidates.isEmpty) {
    final blocked = json['promptFeedback'] is Map;
    if (blocked) throw const AiException(AiErrorType.blocked);
    return null;
  }
  final content = (candidates.first as Map<String, dynamic>)['content'];
  if (content is! Map<String, dynamic>) return null;
  final parts = content['parts'];
  if (parts is! List) return null;
  return parts
      .whereType<Map<String, dynamic>>()
      .map((p) => p['text'])
      .whereType<String>()
      .join();
}
