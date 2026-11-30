import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'local/db.dart';
import 'repositories/note_repository.dart';

// ─── Cache-first posts dan sinkronisasi catatan ───
// Dipisahkan dari repository agar NoteRepository fokus pada CRUD
// (refactoring challenge minggu 5).

/// Model Post sederhana dari JSONPlaceholder.
class Post {
  const Post({required this.id, required this.title, required this.body});

  final int id;
  final String title;
  final String body;

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    id: (json['id'] as num?)?.toInt() ?? 0,
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body};
}

/// Toggle forceOffline agar demo dan testing tidak bergantung pada Wi-Fi.
final forceOfflineProvider = NotifierProvider<ForceOfflineNotifier, bool>(
  ForceOfflineNotifier.new,
);

class ForceOfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

/// Membaca cached posts dari tabel cached_posts.
Future<List<Post>> readCachedPosts() async {
  final db = await openNotesDb();
  final rows = await db.query('cached_posts', orderBy: 'id ASC');
  return rows.map((row) {
    final payload =
        jsonDecode(row['payload'] as String) as Map<String, dynamic>;
    return Post.fromJson(payload);
  }).toList();
}

/// Menyimpan posts ke tabel cached_posts (cache lama diganti).
Future<void> saveCachedPosts(List<Post> posts) async {
  final db = await openNotesDb();
  final batch = db.batch();
  batch.delete('cached_posts');
  for (final post in posts) {
    batch.insert('cached_posts', {
      'id': post.id,
      'payload': jsonEncode(post.toJson()),
      'cached_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  await batch.commit(noResult: true);
}

/// Simulasi GET /posts JSONPlaceholder (5 item) dengan delay jaringan.
Future<List<Post>> fetchPostsFromNetwork() async {
  await Future.delayed(const Duration(seconds: 1));
  return const [
    Post(
      id: 1,
      title: 'sunt aut facere repellat',
      body: 'quia et suscipit suscipit recusandae',
    ),
    Post(
      id: 2,
      title: 'qui est esse',
      body: 'est rerum tempore vitae sequi sint nihil',
    ),
    Post(
      id: 3,
      title: 'ea molestias quasi',
      body: 'et iusto sed quo iure voluptatem',
    ),
    Post(
      id: 4,
      title: 'eum et est occaecati',
      body: 'ullam et saepe reiciendis voluptatem adipisci',
    ),
    Post(
      id: 5,
      title: 'nesciunt quas odio',
      body: 'repudiandae veniam quaerat sunt sed',
    ),
  ];
}

/// Cache-first read: tampilkan cache lokal seketika, refresh di background.
final cachedPostsProvider =
    AsyncNotifierProvider<CachedPostsNotifier, List<Post>>(
      CachedPostsNotifier.new,
    );

class CachedPostsNotifier extends AsyncNotifier<List<Post>> {
  @override
  Future<List<Post>> build() async {
    // 1. Segera kembalikan cache agar UI tidak blank saat offline.
    final cached = await readCachedPosts();
    if (cached.isNotEmpty) {
      // 2. Di background: fetch jaringan -> simpan ke cached_posts -> update.
      _refreshInBackground();
      return cached;
    }
    final isOffline = ref.watch(forceOfflineProvider);
    if (isOffline) return [];
    try {
      final posts = await fetchPostsFromNetwork();
      await saveCachedPosts(posts);
      return posts;
    } catch (_) {
      return [];
    }
  }

  Future<void> _refreshInBackground() async {
    if (ref.read(forceOfflineProvider)) return;
    try {
      final posts = await fetchPostsFromNetwork();
      await saveCachedPosts(posts);
      state = AsyncData(posts);
    } catch (_) {
      // Tetap pakai cache jika network gagal.
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      if (ref.read(forceOfflineProvider)) return readCachedPosts();
      final posts = await fetchPostsFromNetwork();
      await saveCachedPosts(posts);
      return posts;
    });
  }
}

/// Simulasi sinkronisasi catatan kotor (dirty).
///
/// Aturan konflik: last-write-wins berdasarkan `updated_at`. Pada project
/// nyata setiap catatan dirty dikirim ke REST API; catatan ditandai bersih
/// hanya bila server menjawab 2xx.
Future<int> syncNotes(NoteRepository repo) async {
  final dirtyCount = await repo.countDirty();
  if (dirtyCount == 0) return 0;
  await Future.delayed(const Duration(seconds: 1));
  await repo.markAllSynced();
  return dirtyCount;
}
