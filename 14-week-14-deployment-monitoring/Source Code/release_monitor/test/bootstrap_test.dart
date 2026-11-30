import 'package:flutter_test/flutter_test.dart';
import 'package:release_monitor/monitoring/bootstrap.dart';
import 'package:release_monitor/monitoring/monitoring_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'tanpa konfigurasi Firebase aplikasi memakai monitoring lokal',
    () async {
      // Di lingkungan test tidak ada platform channel Firebase, sama seperti
      // build yang belum menjalankan `flutterfire configure`.
      final monitoring = await initMonitoring();
      expect(monitoring, isA<LocalMonitoringService>());
      expect(monitoring.backend, contains('lokal'));
    },
  );
}
