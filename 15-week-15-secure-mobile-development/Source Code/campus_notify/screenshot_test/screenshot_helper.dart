// Helper untuk merender screenshot aplikasi menjadi PNG lewat golden test.
//
// Font Roboto dan Material Icons diambil dari cache Flutter SDK agar teks
// dan ikon tampil seperti di perangkat (bukan kotak-kotak font uji "Ahem").
// Jalankan: flutter test screenshot_test --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Directory _materialFontsDir() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final dir = Directory('$root/bin/cache/artifacts/material_fonts');
    if (dir.existsSync()) return dir;
  }
  // flutter_tester berada di <flutter>/bin/cache/artifacts/engine/<platform>/
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.path != dir.parent.path) {
    final candidate = Directory('${dir.path}/material_fonts');
    if (candidate.existsSync()) return candidate;
    dir = dir.parent;
  }
  throw StateError('Folder material_fonts Flutter SDK tidak ditemukan');
}

Future<void> loadAppFonts() async {
  final dir = _materialFontsDir();
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('${dir.path}/$name').readAsBytes());

  final roboto = FontLoader('Roboto')
    ..addFont(read('roboto-regular.ttf'))
    ..addFont(read('roboto-medium.ttf'))
    ..addFont(read('roboto-bold.ttf'));
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(read('materialicons-regular.otf'));
  await icons.load();
}

/// Mengatur ukuran layar seperti ponsel (393 x 852 dp, DPR 2) dan mematikan
/// kedip kursor agar hasil screenshot stabil.
void usePhoneSize(WidgetTester tester, {Size size = const Size(393, 852)}) {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  EditableText.debugDeterministicCursor = true;
  addTearDown(() {
    tester.view.reset();
    EditableText.debugDeterministicCursor = false;
  });
}

/// Menyimpan tampilan root saat ini sebagai PNG di folder screenshots minggu.
Future<void> capture(WidgetTester tester, String fileName) async {
  debugDisableShadows = false;
  try {
    // Repaint seluruh tree agar semua elevation memakai bayangan asli,
    // bukan garis debug yang dipakai saat debugDisableShadows = true.
    void repaint(Element element) {
      element.renderObject?.markNeedsPaint();
      element.visitChildren(repaint);
    }

    tester.binding.rootElement?.visitChildren(repaint);
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp).first,
      matchesGoldenFile('../../../screenshots/$fileName'),
    );
  } finally {
    debugDisableShadows = true;
  }
}
