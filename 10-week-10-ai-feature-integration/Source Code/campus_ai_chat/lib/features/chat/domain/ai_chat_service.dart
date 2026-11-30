import 'chat_message.dart';

/// Kontrak layanan chat AI. UI dan controller hanya mengenal interface ini,
/// sehingga Gemini, fallback offline, maupun fake test bisa saling ditukar.
abstract interface class AiChatService {
  /// Mengirim riwayat percakapan dan menghasilkan potongan jawaban (streaming).
  Stream<String> streamReply(List<ChatMessage> history);
}

enum AiErrorType { missingKey, invalidKey, quota, network, server, blocked }

class AiException implements Exception {
  const AiException(this.type, [this.detail]);

  final AiErrorType type;
  final String? detail;

  /// Pesan ramah pengguna; detail teknis tidak ditampilkan.
  String get userMessage => switch (type) {
    AiErrorType.missingKey =>
      'API key belum diatur. Buka menu kunci di kanan atas.',
    AiErrorType.invalidKey =>
      'API key ditolak server. Periksa kembali API key.',
    AiErrorType.quota => 'Batas pemakaian AI tercapai. Coba lagi nanti.',
    AiErrorType.network => 'Tidak dapat terhubung ke layanan AI.',
    AiErrorType.server => 'Layanan AI sedang sibuk.',
    AiErrorType.blocked => 'Pertanyaan tidak dapat dijawab oleh AI.',
  };

  @override
  String toString() => 'AiException($type${detail == null ? '' : ': $detail'})';
}
