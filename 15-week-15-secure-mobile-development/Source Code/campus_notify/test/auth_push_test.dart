import 'package:campus_notify/core/format.dart';
import 'package:campus_notify/data/token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

// Versi minggu 8 menguji FakeTokenStore buatan test itu sendiri (tidak
// menyentuh kode aplikasi). Sekarang yang diuji adalah SecureTokenStore asli
// dengan storage mock dari flutter_secure_storage.
void main() {
  group('routeFromMessage (allow-list payload push)', () {
    test('route sah diterima, tanpa slash dinormalisasi', () {
      expect(routeFromMessage({}), '/');
      expect(routeFromMessage({'route': 'pengumuman/3'}), '/pengumuman/3');
      expect(routeFromMessage({'route': '/pengumuman/3'}), '/pengumuman/3');
    });

    test('route di luar allow-list dikembalikan ke beranda', () {
      expect(routeFromMessage({'route': '/admin'}), '/');
      expect(routeFromMessage({'route': '//evil.example.com'}), '/');
      expect(routeFromMessage({'route': '/pengumuman/3?next=/admin'}), '/');
      expect(routeFromMessage({'route': '/pengumuman/../login'}), '/');
    });
  });

  group('SecureTokenStore', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('menyimpan dan membaca token', () async {
      final store = SecureTokenStore();
      await store.save(access: 'a-1', refresh: 'r-1');
      expect(await store.readAccess(), 'a-1');
      expect(await store.readRefresh(), 'r-1');
    });

    test('logout menghapus token sehingga readAccess null', () async {
      final store = SecureTokenStore();
      await store.save(access: 'a-1', refresh: 'r-1');
      await store.clear();
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
    });

    test('clear hanya menghapus kunci sesi, bukan data lain', () async {
      FlutterSecureStorage.setMockInitialValues({'onboarding_done': 'true'});
      final store = SecureTokenStore();
      await store.save(access: 'a-1', refresh: 'r-1');
      await store.clear();
      final other = await const FlutterSecureStorage().read(
        key: 'onboarding_done',
      );
      expect(other, 'true');
    });
  });
}
