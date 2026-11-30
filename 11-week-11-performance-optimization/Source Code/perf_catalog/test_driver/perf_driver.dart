import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

/// Menulis ringkasan timeline (frame build/raster time, missed frames)
/// untuk setiap `reportKey` ke folder build/.
Future<void> main() {
  return integrationDriver(
    responseDataCallback: (data) async {
      if (data == null) return;
      final metrics = <String, dynamic>{};
      for (final entry in data.entries) {
        if (entry.key.endsWith('_metrics')) {
          metrics[entry.key] = entry.value;
          continue;
        }
        final timeline = driver.Timeline.fromJson(
          entry.value as Map<String, dynamic>,
        );
        final summary = driver.TimelineSummary.summarize(timeline);
        await summary.writeTimelineToFile(
          entry.key,
          pretty: true,
          includeSummary: true,
        );
      }
      await File('build/perf_metrics.json')
          .writeAsString(const JsonEncoder.withIndent('  ').convert(metrics));
    },
  );
}
