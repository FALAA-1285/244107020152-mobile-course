import 'package:campus_notify/core/app_config.dart';
import 'package:campus_notify/core/safe_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SafeLog.redact', () {
    test('menyamarkan header Authorization Bearer', () {
      expect(
        SafeLog.redact('Authorization: Bearer abc.DEF-123'),
        'Authorization: Bearer [REDACTED]',
      );
    });

    test('menyamarkan JWT di mana pun', () {
      const jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.c2lnbmF0dXJl';
      expect(SafeLog.redact('token lama $jwt'), 'token lama [JWT]');
    });

    test(
      'menyamarkan password, token, dan api key dalam pasangan key=value',
      () {
        expect(
          SafeLog.redact('password=rahasia123&user=1'),
          'password=[REDACTED]&user=1',
        );
        expect(
          SafeLog.redact('{"refresh_token": "r-xyz", "id": 7}'),
          '{"refresh_token": "[REDACTED]", "id": 7}',
        );
        expect(SafeLog.redact('api_key: AIza123'), 'api_key: [REDACTED]');
      },
    );

    test('menyamarkan email', () {
      expect(SafeLog.redact('login user@kampus.ac.id'), 'login [EMAIL]');
    });

    test('pesan biasa tidak berubah', () {
      const msg = 'Gagal memuat pengumuman (status 500)';
      expect(SafeLog.redact(msg), msg);
    });
  });

  group('AppConfig.requireHttps', () {
    test('default base URL memakai https', () {
      expect(AppConfig.requireHttps(AppConfig.apiBaseUrl).scheme, 'https');
    });

    test('menolak http dan URL rusak', () {
      expect(
        () => AppConfig.requireHttps('http://api.kampus.test'),
        throwsArgumentError,
      );
      expect(() => AppConfig.requireHttps('bukan url'), throwsArgumentError);
    });
  });
}
