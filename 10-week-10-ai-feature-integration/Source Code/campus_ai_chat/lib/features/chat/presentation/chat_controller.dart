import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/daily_quota.dart';
import '../../../core/redactor.dart';
import '../domain/ai_chat_service.dart';
import '../domain/api_key_store.dart';
import '../domain/chat_message.dart';

// Implementasi konkret dipasang di main.dart (composition root) agar layer
// presentation tidak meng-import layer data.
final apiKeyStoreProvider = Provider<ApiKeyStore>(
  (ref) => throw UnimplementedError('apiKeyStoreProvider belum di-override'),
);
final aiChatServiceProvider = Provider<AiChatService>(
  (ref) => throw UnimplementedError('aiChatServiceProvider belum di-override'),
);
final offlineChatServiceProvider = Provider<AiChatService>(
  (ref) =>
      throw UnimplementedError('offlineChatServiceProvider belum di-override'),
);
final dailyQuotaProvider = Provider<DailyQuota>((ref) => DailyQuota());
final redactorProvider = Provider<Redactor>((ref) => const Redactor());

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isStreaming = false,
    this.offlineMode = false,
    this.lastRedacted = false,
    this.lastError,
  });

  final List<ChatMessage> messages;
  final bool isStreaming;
  final bool offlineMode;

  /// `true` jika pesan terakhir pengguna mengandung data pribadi yang disamarkan.
  final bool lastRedacted;

  /// Error terakhir dari AI; dipakai UI untuk menampilkan dialog fallback.
  final AiException? lastError;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isStreaming,
    bool? offlineMode,
    bool? lastRedacted,
    AiException? lastError,
    bool clearError = false,
  }) => ChatState(
    messages: messages ?? this.messages,
    isStreaming: isStreaming ?? this.isStreaming,
    offlineMode: offlineMode ?? this.offlineMode,
    lastRedacted: lastRedacted ?? this.lastRedacted,
    lastError: clearError ? null : lastError ?? this.lastError,
  );
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

class ChatController extends Notifier<ChatState> {
  @override
  ChatState build() => const ChatState();

  void setOfflineMode(bool value) =>
      state = state.copyWith(offlineMode: value, clearError: true);

  Future<void> send(String input) async {
    final text = input.trim();
    if (text.isEmpty || state.isStreaming) return;

    // 1. Samarkan data pribadi sebelum disimpan/dikirim ke AI.
    final safeText = ref.read(redactorProvider).redact(text);
    final history = [
      ...state.messages,
      ChatMessage(role: ChatRole.user, text: safeText),
    ];
    state = state.copyWith(
      messages: [
        ...history,
        const ChatMessage(role: ChatRole.assistant, text: ''),
      ],
      isStreaming: true,
      lastRedacted: safeText != text,
      clearError: true,
    );

    // 2. Mode offline, atau kuota harian habis -> pakai FAQ lokal.
    final offline = state.offlineMode;
    if (!offline && !ref.read(dailyQuotaProvider).tryConsume()) {
      await _fallback(history, const AiException(AiErrorType.quota));
      return;
    }
    final service = offline
        ? ref.read(offlineChatServiceProvider)
        : ref.read(aiChatServiceProvider);
    final source = offline ? ReplySource.offline : ReplySource.ai;

    // 3. Streaming: potongan jawaban ditambahkan ke bubble terakhir.
    final buffer = StringBuffer();
    try {
      await for (final chunk in service.streamReply(history)) {
        buffer.write(chunk);
        _replaceLast(
          ChatMessage(
            role: ChatRole.assistant,
            text: buffer.toString(),
            source: source,
          ),
        );
      }
      if (buffer.isEmpty) {
        throw const AiException(AiErrorType.server, 'respons kosong');
      }
      state = state.copyWith(isStreaming: false);
    } on AiException catch (e) {
      await _fallback(history, e);
    } catch (e) {
      await _fallback(history, AiException(AiErrorType.server, '$e'));
    }
  }

  /// Jawaban cadangan dari FAQ offline + simpan error untuk dialog UI.
  Future<void> _fallback(List<ChatMessage> history, AiException error) async {
    final answer = await ref
        .read(offlineChatServiceProvider)
        .streamReply(history)
        .join();
    _replaceLast(
      ChatMessage(
        role: ChatRole.assistant,
        text: answer,
        source: ReplySource.offline,
      ),
    );
    state = state.copyWith(isStreaming: false, lastError: error);
  }

  void _replaceLast(ChatMessage message) {
    final messages = [...state.messages];
    messages[messages.length - 1] = message;
    state = state.copyWith(messages: messages);
  }
}
