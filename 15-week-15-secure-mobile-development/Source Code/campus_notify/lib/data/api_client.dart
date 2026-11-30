import 'package:dio/dio.dart';

import '../core/app_config.dart';
import '../core/safe_log.dart';
import 'auth_repository.dart';
import 'token_store.dart';

/// Penanda request yang sudah pernah di-retry setelah refresh token.
const _retriedKey = 'auth_retried';

/// Membuat Dio dengan:
/// - base URL dari `--dart-define` dan wajib HTTPS;
/// - header Authorization dari secure storage;
/// - refresh token MAKSIMAL SEKALI per request (mencegah loop 401 tanpa akhir);
/// - sesi dibersihkan + [onSessionExpired] dipanggil jika refresh gagal.
Dio buildApiClient(
  TokenStore store,
  AuthRepository auth, {
  String baseUrl = AppConfig.apiBaseUrl,
  void Function()? onSessionExpired,
  HttpClientAdapter? adapter,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.requireHttps(baseUrl).toString(),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  if (adapter != null) dio.httpClientAdapter = adapter;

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
        final status = e.response?.statusCode;
        final alreadyRetried = e.requestOptions.extra[_retriedKey] == true;
        if (status != 401 || alreadyRetried) return handler.next(e);

        final refresh = await store.readRefresh();
        if (refresh == null || refresh.isEmpty) {
          await _expire(store, onSessionExpired);
          return handler.next(e);
        }
        try {
          final renewed = await auth.refresh(refresh);
          await store.save(access: renewed, refresh: refresh);
          final options = e.requestOptions
            ..extra[_retriedKey] = true
            ..headers['Authorization'] = 'Bearer $renewed';
          return handler.resolve(await dio.fetch<dynamic>(options));
        } on DioException catch (retryError) {
          // Retry tetap 401 → sesi tidak valid lagi.
          if (retryError.response?.statusCode == 401) {
            await _expire(store, onSessionExpired);
          }
          return handler.next(retryError);
        } catch (_) {
          await _expire(store, onSessionExpired);
          return handler.next(e);
        }
      },
    ),
  );
  return dio;
}

Future<void> _expire(TokenStore store, void Function()? onExpired) async {
  SafeLog.d('Sesi kedaluwarsa, token dibersihkan');
  await store.clear();
  onExpired?.call();
}
