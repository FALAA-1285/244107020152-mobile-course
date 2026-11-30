enum ChatRole { user, assistant }

/// Sumber jawaban asisten, ditampilkan sebagai label kecil di UI.
enum ReplySource { ai, offline }

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.text,
    this.source = ReplySource.ai,
    this.isError = false,
  });

  final ChatRole role;
  final String text;
  final ReplySource source;
  final bool isError;

  ChatMessage copyWith({String? text, ReplySource? source, bool? isError}) =>
      ChatMessage(
        role: role,
        text: text ?? this.text,
        source: source ?? this.source,
        isError: isError ?? this.isError,
      );
}
