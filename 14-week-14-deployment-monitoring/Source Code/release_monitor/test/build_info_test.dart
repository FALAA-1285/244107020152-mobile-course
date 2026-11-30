import 'dart:io';

import 'package:release_monitor/build_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BuildInfo.appVersion sama dengan version di pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(BuildInfo.appVersion, match!.group(1));
  });

  test('shortSha memotong hash commit menjadi 7 karakter', () {
    expect(BuildInfo.shortSha.length, lessThanOrEqualTo(7));
  });
}
