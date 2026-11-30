import 'package:flutter/foundation.dart';

import 'analytics_guard.dart';

/// Kontrak monitoring. UI hanya mengenal interface ini sehingga Firebase
/// bisa diganti implementasi lokal (sebelum `flutterfire configure`) atau
/// fake saat test.
abstract interface class MonitoringService {
  /// Nama implementasi untuk ditampilkan di info build.
  String get backend;

  Future<void> logEvent(String name, [Map<String, Object> parameters]);

  Future<void> recordError(Object error, StackTrace? stack, {bool fatal});

  Future<void> recordFlutterFatalError(FlutterErrorDetails details);
}

/// Dipakai bila Firebase belum dikonfigurasi. Mencatat ke memori dan log debug.
class LocalMonitoringService implements MonitoringService {
  final List<String> events = [];
  final List<String> errors = [];

  @override
  String get backend => 'lokal (Firebase belum dikonfigurasi)';

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    final safe = AnalyticsGuard.sanitize(name, parameters ?? const {});
    events.add('${safe.name} ${safe.parameters}');
    if (kDebugMode) debugPrint('[analytics] ${safe.name} ${safe.parameters}');
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  }) async {
    errors.add('${fatal ? 'FATAL' : 'non-fatal'}: ${error.runtimeType}');
    if (kDebugMode) {
      debugPrint('[crash] ${fatal ? 'FATAL' : 'non-fatal'} $error');
    }
  }

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) =>
      recordError(details.exception, details.stack, fatal: true);
}
