import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_notify/data/api_client.dart';
import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTokenStore implements TokenStore {
  FakeTokenStore({this.access, this.refresh});

  String? access;
  String? refresh;
  int clearCalls = 0;

  @override
  Future<void> save({required String access, required String refresh}) async {
    this.access = access;
    this.refresh = refresh;
  }

  @override
  Future<String?> readAccess() async => access;

  @override
  Future<String?> readRefresh() async => refresh;

  @override
  Future<void> clear() async {
    clearCalls++;
    access = null;
    refresh = null;
  }
}

class FakeAuth extends AuthRepository {
  FakeAuth({this.fail = false});

  final bool fail;
  int refreshCalls = 0;

  @override
  Future<String> refresh(String refreshToken) async {
    refreshCalls++;
    if (fail) throw Exception('refresh ditolak');
    return 'access-baru-$refreshCalls';
  }
}

/// Adapter palsu: mengembalikan status dari [statusFor] dan mencatat header.
class ScriptedAdapter implements HttpClientAdapter {
  ScriptedAdapter(this.statusFor);

  final int Function(RequestOptions options, int call) statusFor;
  final List<String?> authHeaders = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    authHeaders.add(options.headers['Authorization'] as String?);
    final status = statusFor(options, authHeaders.length);
    return ResponseBody.fromString(
      jsonEncode({'status': status}),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('401 terus-menerus: refresh hanya sekali, sesi dibersihkan', () async {
    final store = FakeTokenStore(access: 'lama', refresh: 'r');
    final auth = FakeAuth();
    final adapter = ScriptedAdapter((_, _) => 401);
    var expired = 0;
    final dio = buildApiClient(
      store,
      auth,
      adapter: adapter,
      onSessionExpired: () => expired++,
    );

    await expectLater(
      dio.get<dynamic>('/pengumuman'),
      throwsA(isA<DioException>()),
    );

    expect(
      auth.refreshCalls,
      1,
    ); // versi minggu 8: refresh berulang tanpa batas
    expect(adapter.authHeaders, ['Bearer lama', 'Bearer access-baru-1']);
    expect(store.access, isNull);
    expect(expired, 1);
  });

  test(
    '401 lalu sukses setelah refresh: request diulang dengan token baru',
    () async {
      final store = FakeTokenStore(access: 'lama', refresh: 'r');
      final adapter = ScriptedAdapter((_, call) => call == 1 ? 401 : 200);
      final dio = buildApiClient(store, FakeAuth(), adapter: adapter);

      final response = await dio.get<dynamic>('/pengumuman');

      expect(response.statusCode, 200);
      expect(adapter.authHeaders.last, 'Bearer access-baru-1');
      expect(store.access, 'access-baru-1');
    },
  );

  test('refresh gagal: token dihapus dan sesi kedaluwarsa', () async {
    final store = FakeTokenStore(access: 'lama', refresh: 'r');
    var expired = false;
    final dio = buildApiClient(
      store,
      FakeAuth(fail: true),
      adapter: ScriptedAdapter((_, _) => 401),
      onSessionExpired: () => expired = true,
    );

    await expectLater(dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
    expect(store.clearCalls, 1);
    expect(expired, isTrue);
  });

  test('403 tidak memicu refresh (bukan masalah autentikasi)', () async {
    final auth = FakeAuth();
    final dio = buildApiClient(
      FakeTokenStore(access: 'a', refresh: 'r'),
      auth,
      adapter: ScriptedAdapter((_, _) => 403),
    );
    await expectLater(dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
    expect(auth.refreshCalls, 0);
  });

  test('base URL http ditolak', () {
    expect(
      () => buildApiClient(
        FakeTokenStore(),
        FakeAuth(),
        baseUrl: 'http://api.kampus.test',
      ),
      throwsArgumentError,
    );
  });
}
