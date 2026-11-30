import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/catalog_api.dart';
import 'features/catalog/after/after_catalog_page.dart';
import 'features/catalog/before/before_catalog_page.dart';
import 'features/catalog/providers.dart';

/// `--dart-define=USE_REMOTE=true` memakai JSONPlaceholder + gambar jaringan;
/// default memakai data lokal agar profiling tidak dipengaruhi jaringan.
const useRemote = bool.fromEnvironment('USE_REMOTE');

void main() {
  runApp(
    ProviderScope(
      overrides: [
        if (useRemote) catalogApiProvider.overrideWithValue(DioCatalogApi()),
      ],
      child: const PerfCatalogApp(),
    ),
  );
}

class PerfCatalogApp extends StatelessWidget {
  const PerfCatalogApp({super.key, this.initialTab = 1});

  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Perf Catalog',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: HomeShell(initialTab: initialTab),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = 1});

  final int initialTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _tab == 0 ? const BeforeCatalogPage() : const AfterCatalogPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.hourglass_bottom),
            label: 'Sebelum',
          ),
          NavigationDestination(icon: Icon(Icons.bolt), label: 'Sesudah'),
        ],
      ),
    );
  }
}
