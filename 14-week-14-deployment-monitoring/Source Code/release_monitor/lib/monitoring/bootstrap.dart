import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_monitoring_service.dart';
import 'monitoring_service.dart';

/// Menginisialisasi Firebase; jika belum dikonfigurasi (belum ada
/// google-services.json / firebase_options.dart), aplikasi tetap berjalan
/// dengan [LocalMonitoringService].
Future<MonitoringService> initMonitoring() async {
  try {
    await Firebase.initializeApp();
    final service = FirebaseMonitoringService();
    await service.configure();
    return service;
  } catch (e) {
    if (kDebugMode) debugPrint('Firebase belum dikonfigurasi: $e');
    return LocalMonitoringService();
  }
}

/// Dipanggil SETELAH Firebase siap: semua error Flutter dan error async yang
/// tidak tertangani dikirim sebagai crash fatal.
void installErrorHandlers(MonitoringService monitoring) {
  FlutterError.onError = monitoring.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    monitoring.recordError(error, stack, fatal: true);
    return true;
  };
}
