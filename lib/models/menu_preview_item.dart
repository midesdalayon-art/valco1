import '../config/api_config.dart';

class MenuPreviewItem {
  const MenuPreviewItem({
    required this.id,
    required this.name,
    required this.price,
    this.description,
    this.imageUrl,
    this.categoryId,
    this.categoryName,
    required this.isAvailable,
  });

  final int id;
  final String name;
  final double price;
  final String? description;
  final String? imageUrl;
  final int? categoryId;
  final String? categoryName;
  final bool isAvailable;

  factory MenuPreviewItem.fromJson(Map<String, dynamic> json) {
    final category = json['category'];

    return MenuPreviewItem(
      id: json['id'] as int? ?? 0,
      name: json['name']?.toString() ?? '',
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      description: json['description']?.toString(),
      imageUrl: _resolveImageUrl(json),
      categoryId: category is Map<String, dynamic>
          ? _int(category['id'])
          : _int(json['category_id']),
      categoryName: category is Map<String, dynamic>
          ? category['name']?.toString()
          : null,
      isAvailable: _bool(json['is_available']),
    );
  }

  static String? _resolveImageUrl(Map<String, dynamic> json) {
    final candidates = [json['image_url'], json['image_path']];

    for (final candidate in candidates) {
      final value = candidate?.toString().trim();
      if (value == null || value.isEmpty) continue;

      if (value.startsWith('http://') || value.startsWith('https://')) {
        return value;
      }

      final apiBase = Uri.parse(ApiConfig.baseUrl);
      final origin = '${apiBase.scheme}://${apiBase.authority}';
      final normalized = value.startsWith('/')
          ? value
          : value.startsWith('storage/')
          ? '/$value'
          : '/storage/$value';

      return '$origin$normalized';
    }

    return null;
  }

  static bool _bool(dynamic value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;

    final text = value.toString().trim().toLowerCase();
    if (text.isEmpty) return fallback;
    if (text == 'true' || text == '1' || text == 'yes') return true;
    if (text == 'false' || text == '0' || text == 'no') return false;

    return fallback;
  }

  static int? _int(dynamic value) {
    final parsed = int.tryParse(value?.toString() ?? '');
    return parsed;
  }
}
