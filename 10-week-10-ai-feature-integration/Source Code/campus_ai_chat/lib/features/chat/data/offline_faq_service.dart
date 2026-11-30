import '../domain/ai_chat_service.dart';
import '../domain/chat_message.dart';

/// Fallback lokal ketika AI error/offline atau kuota habis.
/// Menjawab berdasarkan kata kunci dari FAQ kampus yang disimpan di aplikasi.
class OfflineFaqService implements AiChatService {
  const OfflineFaqService();

  /// Urutan penting: topik spesifik (UTS, KRS, ...) dicek lebih dulu dari
  /// kata kunci umum "jadwal", agar "jadwal UTS" dijawab dengan info UTS.
  static const _faq = <String, String>{
    'krs':
        'Pengisian KRS dilakukan di SIAKAD pada minggu pertama semester. '
        'Pastikan sudah konsultasi dengan dosen PA.',
    'uts':
        'Jadwal UTS diumumkan oleh jurusan paling lambat satu minggu '
        'sebelum pelaksanaan.',
    'cuti':
        'Pengajuan cuti akademik dilakukan ke bagian akademik dengan '
        'persetujuan dosen PA dan Kajur.',
    'wifi':
        'Wi-Fi kampus memakai akun SSO mahasiswa. Hubungi UPT TIK jika '
        'tidak bisa login.',
    'jadwal':
        'Jadwal kuliah terbaru dapat dilihat di menu Jadwal SIAKAD atau '
        'papan pengumuman jurusan.',
  };

  static const fallback =
      'Mode offline: saya hanya bisa menjawab FAQ (KRS, jadwal, UTS, cuti, '
      'Wi-Fi). Untuk pertanyaan lain, silakan hubungi bagian akademik.';

  String answer(String question) {
    final q = question.toLowerCase();
    for (final entry in _faq.entries) {
      if (q.contains(entry.key)) return entry.value;
    }
    return fallback;
  }

  @override
  Stream<String> streamReply(List<ChatMessage> history) async* {
    final lastUser = history.lastWhere(
      (m) => m.role == ChatRole.user,
      orElse: () => const ChatMessage(role: ChatRole.user, text: ''),
    );
    yield answer(lastUser.text);
  }
}
