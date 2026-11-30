import 'package:dio/dio.dart';

/// Mengulang request yang gagal karena jaringan/timeout/5xx dengan jeda
/// bertahap (1 s, 2 s, 5 s). Error 4xx tidak diulang karena bukan masalah
/// sementara.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(
    this._dio, {
    this.delays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 5),
    ],
  });

  final Dio _dio;
  final List<Duration> delays;

  static const _attemptKey = 'retry_attempt';

  static bool shouldRetry(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.connectionError => true,
    DioExceptionType.badResponse => (e.response?.statusCode ?? 0) >= 500,
    _ => false,
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra[_attemptKey] as int?) ?? 0;
    if (!shouldRetry(err) || attempt >= delays.length) {
      return handler.next(err);
    }
    await Future<void>.delayed(delays[attempt]);
    final options = err.requestOptions..extra[_attemptKey] = attempt + 1;
    try {
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
