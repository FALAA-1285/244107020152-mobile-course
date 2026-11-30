import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_notify/data/api_client.dart';
import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/data/device_repository.dart';
import 'package:campus_notify/data/token_store.dart';
import 'package:campus_notify/routes.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';

/// Server palsu: selalu menjawab [status], mencatat header Authorization.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status);

  final int status;
  final List<String?> authHeaders = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    authHeaders.add(options.headers['Authorization'] as String?);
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

class _CountingAuth extends AuthRepository {
  _CountingAuth({this.fail = false});

  final bool fail;
  int refreshCalls = 0;

  @override
  Future<String> refresh(String refreshToken) async {
    refreshCalls++;
    if (fail) throw Exception('refresh ditolak server');
    return 'access-baru';
  }
}

void main() {
  test('routeFromMessage menangani route kosong dan tanpa slash', () {
    expect(routeFromMessage({}), '/');
    expect(routeFromMessage({'route': 'pengumuman/3'}), '/pengumuman/3');
    expect(routeFromMessage({'route': '/pengumuman/3'}), '/pengumuman/3');
  });

  test('data payload membawa id pengumuman', () {
    const data = {'route': '/pengumuman/3', 'id': '3'};
    expect(data['id'], '3');
    expect(routeFromMessage(data), '/pengumuman/3');
  });

  test('provider auth membaca status login dari token', () async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'mock-access'});
    final loggedIn = ProviderContainer();
    addTearDown(loggedIn.dispose);
    expect(await loggedIn.read(authStateProvider.future), isTrue);

    FlutterSecureStorage.setMockInitialValues({});
    final loggedOut = ProviderContainer();
    addTearDown(loggedOut.dispose);
    expect(await loggedOut.read(authStateProvider.future), isFalse);
  });

  test('refresh gagal -> sesi dibersihkan (paksa login ulang)', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = TokenStore();
    await store.save(access: 'lama', refresh: 'r');
    final auth = _CountingAuth(fail: true);
    final dio = buildApiClient(store, auth)
      ..httpClientAdapter = _FakeAdapter(401);

    await expectLater(
      dio.get<dynamic>('/pengumuman'),
      throwsA(isA<DioException>()),
    );
    expect(auth.refreshCalls, 1);
    expect(await store.readAccess(), isNull);
  });

  test('401 berulang: refresh hanya sekali lalu sesi dibersihkan', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = TokenStore();
    await store.save(access: 'lama', refresh: 'r');
    final auth = _CountingAuth();
    final adapter = _FakeAdapter(401);
    final dio = buildApiClient(store, auth)..httpClientAdapter = adapter;

    await expectLater(
      dio.get<dynamic>('/pengumuman'),
      throwsA(isA<DioException>()),
    );
    expect(auth.refreshCalls, 1);
    expect(adapter.authHeaders, ['Bearer lama', 'Bearer access-baru']);
    expect(await store.readAccess(), isNull);
  });

  test('maskToken tidak pernah menampilkan token penuh', () {
    const token = 'dQw4w9WgXcQ:APA91bHfakeTokenUntukTest';
    expect(maskToken(token), 'dQw4w9WgXcQ:...');
    expect(maskToken('pendek'), '***');
  });
}
