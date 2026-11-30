import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../widgets/catalog_tile.dart';
import '../widgets/live_clock.dart';

/// Versi teroptimasi:
/// - ListView.builder + itemExtent (lazy, hanya item terlihat yang dibangun);
/// - pagination 20 item, dimuat 200 px sebelum ujung list;
/// - jam terisolasi di RepaintBoundary, timer di-cancel di dispose();
/// - favorit lewat provider + select (hanya 1 tile rebuild);
/// - gambar di-decode sesuai ukuran tampil (cacheWidth).
class AfterCatalogPage extends ConsumerStatefulWidget {
  const AfterCatalogPage({super.key});

  @override
  ConsumerState<AfterCatalogPage> createState() => _AfterCatalogPageState();
}

class _AfterCatalogPageState extends ConsumerState<AfterCatalogPage> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  void _onScroll() {
    final position = _controller.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      ref.read(catalogPagerProvider.notifier).loadNext();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(catalogPagerProvider);
    return Scaffold(
      appBar: AppBar(
        // Flexible + ellipsis: judul tidak overflow di layar sempit atau
        // saat ukuran teks aksesibilitas diperbesar.
        title: const Row(
          children: [
            Flexible(
              child: Text('Sesudah · ', overflow: TextOverflow.ellipsis),
            ),
            RepaintBoundary(child: LiveClock()),
          ],
        ),
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(CatalogPageState state) {
    if (state.items.isEmpty && state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.items.isEmpty && state.error != null) {
      return Center(
        child: FilledButton(
          onPressed: ref.read(catalogPagerProvider.notifier).loadNext,
          child: const Text('Coba lagi'),
        ),
      );
    }
    final showFooter = state.hasMore || state.error != null;
    return ListView.builder(
      key: const Key('after-list'),
      controller: _controller,
      itemExtent: catalogTileExtent,
      itemCount: state.items.length + (showFooter ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= state.items.length) return const _LoadingFooter();
        final item = state.items[index];
        return CatalogTile(key: ValueKey(item.id), item: item);
      },
    );
  }
}

class _LoadingFooter extends StatelessWidget {
  const _LoadingFooter();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
