import 'package:dio/dio.dart';

import 'auth_repository.dart';
import 'token_store.dart';

/// Penanda request yang sudah diulang setelah refresh token.
const _retriedKey = 'auth_retried';

Dio buildApiClient(TokenStore store, AuthRepository auth) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example-campus-api.test'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final access = await store.readAccess();
        if (access != null) {
          options.headers['Authorization'] = 'Bearer $access';
        }
        handler.next(options);
      },
      onError: (e, handler) async {
        // Refresh hanya SATU kali per request. Tanpa penanda ini, request
        // ulang yang tetap 401 memicu refresh lagi tanpa batas.
        final alreadyRetried = e.requestOptions.extra[_retriedKey] == true;
        if (e.response?.statusCode == 401 && !alreadyRetried) {
          final refresh = await store.readRefresh();
          if (refresh == null) return handler.next(e);
          try {
            final renewed = await auth.refresh(refresh);
            await store.save(access: renewed, refresh: refresh);
            final retry = await dio.fetch<dynamic>(
              e.requestOptions
                ..extra[_retriedKey] = true
                ..headers['Authorization'] = 'Bearer $renewed',
            );
            return handler.resolve(retry);
          } catch (_) {
            await store.clear(); // refresh/ulang gagal -> paksa login ulang
          }
        }
        handler.next(e);
      },
    ),
  );
  return dio;
}
