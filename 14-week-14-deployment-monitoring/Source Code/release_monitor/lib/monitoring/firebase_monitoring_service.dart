import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'analytics_guard.dart';
import 'monitoring_service.dart';

/// Implementasi Firebase (aktif setelah `flutterfire configure`).
class FirebaseMonitoringService implements MonitoringService {
  FirebaseMonitoringService({
    FirebaseAnalytics? analytics,
    FirebaseCrashlytics? crashlytics,
  }) : _analytics = analytics ?? FirebaseAnalytics.instance,
       _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;

  @override
  String get backend => 'Firebase Crashlytics + Analytics';

  /// Koleksi dimatikan di debug agar dashboard hanya berisi data build uji.
  Future<void> configure() =>
      _crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) {
    final safe = AnalyticsGuard.sanitize(name, parameters ?? const {});
    return _analytics.logEvent(name: safe.name, parameters: safe.parameters);
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  }) => _crashlytics.recordError(error, stack, fatal: fatal);

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) =>
      _crashlytics.recordFlutterFatalError(details);
}
