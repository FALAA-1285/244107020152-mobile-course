import 'catalog_api.dart';
import 'catalog_item.dart';

class _CacheEntry {
  _CacheEntry(this.items, this.fetchedAt);

  final List<CatalogItem> items;
  final DateTime fetchedAt;
}

/// Repository dengan strategi stale-while-revalidate (SWR):
/// - cache segar (< [maxAge]) → langsung dipakai, tanpa request;
/// - cache basi → data lama langsung dikembalikan, lalu diperbarui di
///   background ([onRevalidated] dipanggil bila data baru tiba);
/// - tanpa cache → request jaringan.
class CatalogRepository {
  CatalogRepository(
    this._api, {
    this.maxAge = const Duration(minutes: 5),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final CatalogApi _api;
  final Duration maxAge;
  final DateTime Function() _clock;
  final Map<int, _CacheEntry> _cache = {};
  final Set<int> _revalidating = {};

  Future<List<CatalogItem>> getPage(
    int page, {
    int limit = 20,
    void Function(List<CatalogItem> fresh)? onRevalidated,
  }) async {
    final cached = _cache[page];
    if (cached != null) {
      final age = _clock().difference(cached.fetchedAt);
      if (age > maxAge) _revalidate(page, limit, onRevalidated);
      return cached.items;
    }
    return _fetch(page, limit);
  }

  Future<List<CatalogItem>> _fetch(int page, int limit) async {
    final items = await _api.fetchPage(page, limit: limit);
    _cache[page] = _CacheEntry(items, _clock());
    return items;
  }

  void _revalidate(
    int page,
    int limit,
    void Function(List<CatalogItem>)? onRevalidated,
  ) {
    if (!_revalidating.add(page)) return; // cegah revalidate ganda
    _fetch(page, limit)
        .then((fresh) => onRevalidated?.call(fresh))
        .catchError((Object _) {}) // tetap pakai data lama bila gagal
        .whenComplete(() => _revalidating.remove(page));
  }
}
