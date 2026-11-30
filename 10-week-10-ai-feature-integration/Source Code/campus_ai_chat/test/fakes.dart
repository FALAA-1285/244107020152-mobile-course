import 'package:campus_ai_chat/features/chat/domain/ai_chat_service.dart';
import 'package:campus_ai_chat/features/chat/domain/chat_message.dart';

/// Layanan AI palsu: mengeluarkan potongan teks tetap atau melempar error.
class FakeAiChatService implements AiChatService {
  FakeAiChatService({
    this.chunks = const ['Halo', ', ini jawaban AI.'],
    this.error,
  });

  final List<String> chunks;
  final AiException? error;
  final List<List<ChatMessage>> receivedHistories = [];

  @override
  Stream<String> streamReply(List<ChatMessage> history) async* {
    receivedHistories.add(history);
    for (final chunk in chunks) {
      await Future<void>.delayed(Duration.zero);
      yield chunk;
    }
    if (error != null) throw error!;
  }
}
