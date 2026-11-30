import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'pages/paged_post_page.dart';
import 'pages/post_detail_page.dart';

void main() => runApp(const ProviderScope(child: MyApp()));

/// Konfigurasi GoRouter dengan dua rute:
/// - '/' : halaman utama (PagedPostPage dengan infinite scroll)
/// - '/post/:id' : halaman detail post
final _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const PagedPostPage()),
    GoRoute(
      path: '/post/:id',
      // tryParse: path seperti /post/abc tidak membuat aplikasi crash.
      builder: (context, state) => PostDetailPage(
        postId: int.tryParse(state.pathParameters['id'] ?? ''),
      ),
    ),
  ],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Week 4 - REST API',
    theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
    routerConfig: _router,
  );
}
