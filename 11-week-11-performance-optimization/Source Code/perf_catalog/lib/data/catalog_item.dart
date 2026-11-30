class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.title,
    required this.category,
    required this.imageUrl,
  });

  final int id;
  final String title;
  final String category;

  /// `asset:<path>` untuk gambar lokal, selain itu URL jaringan.
  final String imageUrl;

  bool get isAsset => imageUrl.startsWith('asset:');
  String get assetPath => imageUrl.substring('asset:'.length);

  /// Hanya field yang dibutuhkan UI yang diambil dari JSON (field minimal).
  factory CatalogItem.fromPostJson(Map<String, dynamic> json) {
    final id = json['id'] is num ? (json['id'] as num).toInt() : 0;
    return CatalogItem(
      id: id,
      title: json['title'] is String ? json['title'] as String : '',
      category: 'User ${json['userId'] ?? '-'}',
      imageUrl: 'https://picsum.photos/id/${id % 100}/600/400',
    );
  }
}
