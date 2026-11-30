import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/post.dart';
import 'paged_posts.dart';
import 'providers.dart';

/// Detail post berdasarkan id.
///
/// 1. Dicari dulu di data yang sudah dimuat (halaman paged / list penuh)
///    sehingga tidak ada request tambahan saat membuka detail dari list.
/// 2. Bila belum ada (misalnya `/post/42` dibuka langsung lewat URL),
///    diambil lewat repository: GET /posts/{id}.
final postDetailProvider = FutureProvider.family<Post, int>((ref, id) async {
  final loaded = [
    ...ref.read(pagedPostsProvider).items,
    ...?ref.read(postListProvider).value,
  ];
  for (final post in loaded) {
    if (post.id == id) return post;
  }
  return ref.read(postRepositoryProvider).fetchPost(id);
}, retry: (retryCount, error) => null);
