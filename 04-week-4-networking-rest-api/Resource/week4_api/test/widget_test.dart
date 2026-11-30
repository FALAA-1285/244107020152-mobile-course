import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week4_api/data/models/post.dart';
import 'package:week4_api/data/paged_posts.dart';
import 'package:week4_api/data/providers.dart';
import 'package:week4_api/data/repositories/post_repository.dart';
import 'package:week4_api/pages/post_detail_page.dart';

/// Repository palsu: 10 post di halaman pertama, mencatat panggilan detail.
class _FakeRepository extends PostRepository {
  _FakeRepository({this.failDetail = false}) : super(Dio());

  final bool failDetail;
  final List<int> detailCalls = [];

  Post _post(int id) =>
      Post(userId: 1, id: id, title: 'Judul $id', body: 'Isi lengkap $id');

  @override
  Future<List<Post>> fetchPosts() async => [
    for (var i = 1; i <= 10; i++) _post(i),
  ];

  @override
  Future<List<Post>> fetchPostsPage({
    required int page,
    int limit = 10,
  }) async => page == 1 ? fetchPosts() : const [];

  @override
  Future<Post> fetchPost(int id) async {
    detailCalls.add(id);
    if (failDetail) {
      throw DioException(
        requestOptions: RequestOptions(path: '/posts/$id'),
        type: DioExceptionType.connectionError,
      );
    }
    return _post(id);
  }
}

Future<ProviderContainer> _pumpDetail(
  WidgetTester tester,
  _FakeRepository repo,
  int? id, {
  bool preloadList = false,
}) async {
  final container = ProviderContainer(
    overrides: [postRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  if (preloadList) {
    container.listen(pagedPostsProvider, (_, _) {});
    await tester.pump(); // microtask loadFirstPage selesai
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: PostDetailPage(postId: id)),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('detail dari list yang sudah dimuat tidak request ulang', (
    tester,
  ) async {
    final repo = _FakeRepository();
    await _pumpDetail(tester, repo, 3, preloadList: true);

    expect(find.text('Judul 3'), findsOneWidget);
    expect(find.text('Isi lengkap 3'), findsOneWidget);
    expect(repo.detailCalls, isEmpty);
  });

  testWidgets('detail dibuka langsung lewat URL mengambil dari repository', (
    tester,
  ) async {
    final repo = _FakeRepository();
    await _pumpDetail(tester, repo, 42);

    expect(find.text('Judul 42'), findsOneWidget);
    expect(repo.detailCalls, [42]);
  });

  testWidgets('gagal memuat detail menampilkan pesan ramah dan Coba lagi', (
    tester,
  ) async {
    await _pumpDetail(tester, _FakeRepository(failDetail: true), 42);

    expect(find.textContaining('terhubung'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('id bukan angka tidak crash', (tester) async {
    await _pumpDetail(tester, _FakeRepository(), null);
    expect(find.text('Post tidak ditemukan.'), findsOneWidget);
  });
}
