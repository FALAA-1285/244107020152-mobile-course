import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perf_catalog/data/catalog_api.dart';
import 'package:perf_catalog/data/catalog_repository.dart';
import 'package:perf_catalog/data/retry_interceptor.dart';
import 'package:perf_catalog/features/catalog/providers.dart';

void main() {
  group('CatalogRepository (stale-while-revalidate)', () {
    test('cache segar dipakai tanpa request kedua', () async {
      final api = FakeCatalogApi(latency: Duration.zero);
      final repo = CatalogRepository(api);
      await repo.getPage(1);
      await repo.getPage(1);
      expect(api.calls, 1);
    });

    test(
      'cache basi dikembalikan langsung lalu diperbarui di background',
      () async {
        var now = DateTime(2026, 11, 30, 8);
        final api = FakeCatalogApi(latency: Duration.zero);
        final repo = CatalogRepository(api, clock: () => now);
        final first = await repo.getPage(1);

        now = now.add(const Duration(minutes: 10));
        var revalidated = 0;
        final stale = await repo.getPage(
          1,
          onRevalidated: (_) => revalidated++,
        );
        // panggilan kedua saat revalidate berjalan tidak memicu request ganda
        await repo.getPage(1, onRevalidated: (_) => revalidated++);

        expect(identical(stale, first), isTrue);
        await Future<void>.delayed(Duration.zero);
        expect(api.calls, 2);
        expect(revalidated, 1);
      },
    );
  });

  group('CatalogPager (pagination)', () {
    ProviderContainer container(FakeCatalogApi api) {
      final c = ProviderContainer(
        overrides: [catalogApiProvider.overrideWithValue(api)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('memuat 20 item per halaman dan berhenti saat data habis', () async {
      final api = FakeCatalogApi(total: 45, latency: Duration.zero);
      final c = container(api);
      final pager = c.read(catalogPagerProvider.notifier);
      await pager.loadNext();
      await Future<void>.delayed(Duration.zero); // microtask build
      await pager.loadNext();
      await pager.loadNext();
      await pager.loadNext(); // hasMore=false → diabaikan

      final state = c.read(catalogPagerProvider);
      expect(state.items, hasLength(45));
      expect(state.hasMore, isFalse);
      expect(api.calls, 3);
    });

    test('loadNext bersamaan tidak membuat request ganda', () async {
      final api = FakeCatalogApi(latency: const Duration(milliseconds: 10));
      final c = container(api);
      final pager = c.read(catalogPagerProvider.notifier);
      await Future.wait([pager.loadNext(), pager.loadNext(), pager.loadNext()]);
      expect(api.calls, 1);
      expect(c.read(catalogPagerProvider).items, hasLength(20));
    });
  });

  group('RetryInterceptor.shouldRetry', () {
    DioException error(DioExceptionType type, [int? status]) => DioException(
      requestOptions: RequestOptions(),
      type: type,
      response: status == null
          ? null
          : Response(requestOptions: RequestOptions(), statusCode: status),
    );

    test('mengulang timeout, connection error, dan 5xx', () {
      expect(
        RetryInterceptor.shouldRetry(error(DioExceptionType.connectionTimeout)),
        isTrue,
      );
      expect(
        RetryInterceptor.shouldRetry(error(DioExceptionType.connectionError)),
        isTrue,
      );
      expect(
        RetryInterceptor.shouldRetry(error(DioExceptionType.badResponse, 503)),
        isTrue,
      );
    });

    test('tidak mengulang 4xx dan request yang dibatalkan', () {
      expect(
        RetryInterceptor.shouldRetry(error(DioExceptionType.badResponse, 404)),
        isFalse,
      );
      expect(
        RetryInterceptor.shouldRetry(error(DioExceptionType.cancel)),
        isFalse,
      );
    });
  });
}
