import 'package:dio/dio.dart';

import 'catalog_item.dart';
import 'retry_interceptor.dart';

abstract interface class CatalogApi {
  /// Halaman dimulai dari 1. List kosong berarti data sudah habis.
  Future<List<CatalogItem>> fetchPage(int page, {int limit = 20});
}

/// API lokal deterministik (1000 item, gambar dari asset) untuk demo offline,
/// test, dan benchmark agar hasil tidak dipengaruhi kondisi jaringan.
class FakeCatalogApi implements CatalogApi {
  FakeCatalogApi({
    this.total = 1000,
    this.latency = const Duration(milliseconds: 250),
  });

  final int total;
  final Duration latency;
  int calls = 0;

  static const _categories = ['Akademik', 'Beasiswa', 'Lomba', 'UKM', 'Karier'];

  static CatalogItem itemAt(int id) => CatalogItem(
    id: id,
    title: 'Pengumuman #$id: ${_categories[id % 5]} semester ganjil',
    category: _categories[id % 5],
    imageUrl: 'asset:assets/images/banner_${id % 6 + 1}.jpg',
  );

  @override
  Future<List<CatalogItem>> fetchPage(int page, {int limit = 20}) async {
    calls++;
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final start = (page - 1) * limit + 1;
    if (start > total) return const [];
    final end = (start + limit - 1).clamp(start, total);
    return [for (var id = start; id <= end; id++) itemAt(id)];
  }
}

/// API jaringan (JSONPlaceholder) dengan Dio, timeout, dan retry.
class DioCatalogApi implements CatalogApi {
  DioCatalogApi([Dio? dio]) : _dio = dio ?? createDio();

  final Dio _dio;

  static Dio createDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://jsonplaceholder.typicode.com',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(RetryInterceptor(dio));
    return dio;
  }

  @override
  Future<List<CatalogItem>> fetchPage(int page, {int limit = 20}) async {
    final response = await _dio.get<List<dynamic>>(
      '/posts',
      queryParameters: {'_page': page, '_limit': limit},
    );
    return (response.data ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CatalogItem.fromPostJson)
        .toList();
  }
}
