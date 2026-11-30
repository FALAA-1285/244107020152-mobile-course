import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Logging aman:
/// - hanya aktif di debug (`debugPrint` tetap tercetak di release, ini tidak);
/// - token, header Authorization, JWT, password, dan email disamarkan.
class SafeLog {
  const SafeLog._();

  static final List<(RegExp, String Function(Match))> _rules = [
    (
      RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
      (_) => 'Bearer [REDACTED]',
    ),
    (RegExp(r'eyJ[\w-]+\.[\w-]+\.[\w-]+'), (_) => '[JWT]'),
    (
      RegExp(
        r'''((?:access|refresh|fcm)?_?token|password|secret|api[_-]?key)(["']?\s*[:=]\s*["']?)[^\s,"'}&]+''',
        caseSensitive: false,
      ),
      (m) => '${m[1]}${m[2]}[REDACTED]',
    ),
    (RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+'), (_) => '[EMAIL]'),
  ];

  static String redact(String message) {
    var result = message;
    for (final (pattern, replace) in _rules) {
      result = result.replaceAllMapped(pattern, replace);
    }
    return result;
  }

  static void d(String message, {String name = 'campus_notify'}) {
    if (!kDebugMode) return;
    developer.log(redact(message), name: name);
  }
}
