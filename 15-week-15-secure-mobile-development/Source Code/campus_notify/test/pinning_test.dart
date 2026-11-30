import 'dart:io';

import 'package:campus_notify/data/pinned_http.dart';
import 'package:flutter_test/flutter_test.dart';

const _dir = 'test/fixtures/certs';

/// Server HTTPS lokal dengan sertifikat [name]_server.pem.
Future<HttpServer> _serve(String name) async {
  final context = SecurityContext()
    ..useCertificateChain('$_dir/${name}_server.pem')
    ..usePrivateKey('$_dir/${name}_server.key');
  final server = await HttpServer.bindSecure(
    InternetAddress.loopbackIPv4,
    0,
    context,
  );
  server.listen((request) {
    request.response
      ..statusCode = 200
      ..write('ok')
      ..close();
  });
  return server;
}

Future<int> _get(HttpClient client, HttpServer server) async {
  final request = await client.getUrl(
    Uri.parse('https://localhost:${server.port}/'),
  );
  final response = await request.close();
  await response.drain<void>();
  return response.statusCode;
}

void main() {
  final pinnedCa = File('$_dir/pinned_ca.pem').readAsBytesSync();

  test('asset api_ca.pem sama dengan CA yang di-pin', () {
    expect(File(pinnedCaAsset).readAsBytesSync(), pinnedCa);
  });

  test('server dengan sertifikat dari CA ter-pin diterima', () async {
    final server = await _serve('pinned');
    addTearDown(() => server.close(force: true));
    final client = createPinnedHttpClient(pinnedCa);
    addTearDown(client.close);

    expect(await _get(client, server), 200);
  });

  test('server dengan sertifikat CA lain (MITM) ditolak', () async {
    final server = await _serve('rogue');
    addTearDown(() => server.close(force: true));
    final client = createPinnedHttpClient(pinnedCa);
    addTearDown(client.close);

    await expectLater(_get(client, server), throwsA(isA<HandshakeException>()));
  });

  test('HttpClient biasa juga menolak CA asing (pembanding)', () async {
    final server = await _serve('pinned');
    addTearDown(() => server.close(force: true));
    final client = HttpClient(); // hanya CA sistem; CA uji tidak dikenal
    addTearDown(client.close);

    await expectLater(_get(client, server), throwsA(isA<HandshakeException>()));
  });
}
