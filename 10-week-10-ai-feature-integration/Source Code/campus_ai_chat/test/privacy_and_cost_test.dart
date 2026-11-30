import 'package:campus_ai_chat/core/daily_quota.dart';
import 'package:campus_ai_chat/core/redactor.dart';
import 'package:campus_ai_chat/features/chat/data/offline_faq_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Redactor', () {
    const redactor = Redactor();

    test('menyamarkan email, NIK, nomor HP, dan NIM', () {
      final result = redactor.redact(
        'Saya budi@mail.com NIK 3507123456789012 HP 0812-3456-7890 '
        'NIM 2441070201',
      );
      expect(result, 'Saya [EMAIL] NIK [NIK] HP [TELEPON] NIM [NIM]');
    });

    test('format +62 juga disamarkan', () {
      expect(redactor.redact('hubungi +6281234567890'), 'hubungi [TELEPON]');
    });

    test('teks tanpa data pribadi tidak berubah', () {
      const text = 'Kapan jadwal UTS semester 5 tahun 2026?';
      expect(redactor.redact(text), text);
      expect(redactor.containsSensitive(text), isFalse);
    });
  });

  group('DailyQuota', () {
    test('menolak request setelah batas harian', () {
      final quota = DailyQuota(limit: 2, clock: () => DateTime(2026, 11, 30));
      expect(quota.tryConsume(), isTrue);
      expect(quota.tryConsume(), isTrue);
      expect(quota.tryConsume(), isFalse);
      expect(quota.remaining, 0);
    });

    test('kuota kembali penuh di hari berikutnya', () {
      var now = DateTime(2026, 11, 30, 23);
      final quota = DailyQuota(limit: 1, clock: () => now);
      expect(quota.tryConsume(), isTrue);
      expect(quota.tryConsume(), isFalse);
      now = DateTime(2026, 12, 1, 0, 5);
      expect(quota.tryConsume(), isTrue);
    });
  });

  group('OfflineFaqService', () {
    const faq = OfflineFaqService();

    test('topik spesifik menang atas kata kunci umum "jadwal"', () {
      expect(faq.answer('jadwal UTS kapan?'), contains('UTS'));
      expect(faq.answer('jadwal kuliah'), contains('SIAKAD'));
    });

    test('pertanyaan di luar FAQ mendapat jawaban fallback', () {
      expect(faq.answer('resep nasi goreng'), OfflineFaqService.fallback);
    });
  });
}
