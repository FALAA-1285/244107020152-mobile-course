import 'dart:io';

import 'package:dio/io.dart';
import 'package:flutter/services.dart';

/// Lokasi CA yang di-pin (sertifikat publik, bukan private key).
const pinnedCaAsset = 'assets/certs/api_ca.pem';

/// HttpClient yang HANYA mempercayai CA di [caPem] (certificate pinning
/// tingkat CA). `badCertificateCallback` selalu `false` sehingga sertifikat
/// lain ditolak, termasuk CA "tepercaya" sistem yang dipasang penyerang.
HttpClient createPinnedHttpClient(List<int> caPem) {
  final context = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(caPem);
  return HttpClient(context: context)
    ..badCertificateCallback = (cert, host, port) => false;
}

IOHttpClientAdapter createPinnedAdapter(List<int> caPem) =>
    IOHttpClientAdapter(createHttpClient: () => createPinnedHttpClient(caPem));

/// Memuat CA dari asset. Rotasi: simpan CA cadangan (backup pin) di asset
/// berikutnya sebelum CA lama kedaluwarsa.
Future<IOHttpClientAdapter> loadPinnedAdapter() async {
  final data = await rootBundle.load(pinnedCaAsset);
  return createPinnedAdapter(data.buffer.asUint8List());
}
