import 'package:asyncvalue/main.dart';
import 'package:asyncvalue/providers/product_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notifier yang selalu gagal, untuk menguji state error.
class _FailingProducts extends ProductsNotifier {
  @override
  Future<List<String>> build() async =>
      throw Exception('Gagal terhubung ke server');
}

void main() {
  testWidgets('loading 2 detik lalu daftar produk tampil', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Keyboard'), findsOneWidget);
    expect(find.text('Monitor'), findsOneWidget);
  });

  testWidgets('error menampilkan pesan dan tombol Coba lagi', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [productsProvider.overrideWith(_FailingProducts.new)],
        retry: (retryCount, error) => null, // matikan retry otomatis Riverpod 3
        child: const MyApp(),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Gagal terhubung ke server'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
