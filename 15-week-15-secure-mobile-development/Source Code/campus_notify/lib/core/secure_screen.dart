import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Mengaktifkan FLAG_SECURE (Android) untuk layar sensitif.
/// Di platform lain/test, channel tidak tersedia dan panggilan diabaikan.
class SecureScreen {
  const SecureScreen._();

  static const channel = MethodChannel('campus_notify/secure_screen');

  static Future<void> enable() => _call('enable');

  static Future<void> disable() => _call('disable');

  static Future<void> _call(String method) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await channel.invokeMethod<void>(method);
    } on MissingPluginException {
      // Tidak ada handler native (misalnya saat test) – abaikan.
    }
  }
}
