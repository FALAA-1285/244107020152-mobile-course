import 'package:dio/dio.dart';

/// Mendaftarkan token FCM perangkat ke backend kampus: `POST /devices`.
class DeviceRepository {
  DeviceRepository(this._dio);

  final Dio _dio;

  Future<void> register(String fcmToken, {required String platform}) {
    return _dio.post<void>(
      '/devices',
      data: {'fcm_token': fcmToken, 'platform': platform},
    );
  }
}

/// Potongan token yang aman untuk ditampilkan/di-log (12 karakter pertama).
String maskToken(String token) =>
    token.length <= 12 ? '***' : '${token.substring(0, 12)}...';
