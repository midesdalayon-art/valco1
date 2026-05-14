class GalleryItem {
  const GalleryItem({required this.id, required this.title, this.imageUrl});

  final int id;
  final String title;
  final String? imageUrl;

  factory GalleryItem.fromJson(Map<String, dynamic> json) {
    return GalleryItem(
      id: json['id'] as int? ?? 0,
      title: json['title']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
    );
  }
}
