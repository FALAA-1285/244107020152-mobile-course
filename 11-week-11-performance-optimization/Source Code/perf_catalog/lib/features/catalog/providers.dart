import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog_api.dart';
import '../../data/catalog_item.dart';
import '../../data/catalog_repository.dart';

final catalogApiProvider = Provider<CatalogApi>((ref) => FakeCatalogApi());

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(catalogApiProvider)),
);

class CatalogPageState {
  const CatalogPageState({
    this.items = const [],
    this.page = 0,
    this.isLoading = false,
    this.hasMore = true,
    this.error,
  });

  final List<CatalogItem> items;
  final int page;
  final bool isLoading;
  final bool hasMore;
  final Object? error;

  CatalogPageState copyWith({
    List<CatalogItem>? items,
    int? page,
    bool? isLoading,
    bool? hasMore,
    Object? error,
    bool clearError = false,
  }) => CatalogPageState(
    items: items ?? this.items,
    page: page ?? this.page,
    isLoading: isLoading ?? this.isLoading,
    hasMore: hasMore ?? this.hasMore,
    error: clearError ? null : error ?? this.error,
  );
}

const pageSize = 20;

/// Pagination: memuat 20 item per halaman, dengan guard agar tidak ada
/// request ganda dan berhenti saat data habis.
final catalogPagerProvider = NotifierProvider<CatalogPager, CatalogPageState>(
  CatalogPager.new,
);

class CatalogPager extends Notifier<CatalogPageState> {
  @override
  CatalogPageState build() {
    Future.microtask(loadNext);
    return const CatalogPageState();
  }

  Future<void> loadNext() async {
    if (state.isLoading || !state.hasMore) return;
    state = state.copyWith(isLoading: true, clearError: true);
    final next = state.page + 1;
    try {
      final items = await ref
          .read(catalogRepositoryProvider)
          .getPage(next, limit: pageSize);
      state = state.copyWith(
        items: [...state.items, ...items],
        page: next,
        isLoading: false,
        hasMore: items.length == pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e);
    }
  }
}

/// Favorit disimpan terpisah dari daftar item agar menandai satu item tidak
/// membangun ulang seluruh list.
final favoritesProvider = NotifierProvider<Favorites, Set<int>>(Favorites.new);

class Favorites extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  void toggle(int id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
}
