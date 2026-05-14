import 'admin_category.dart';

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

bool _asBool(dynamic value, {bool fallback = true}) {
  if (value is bool) return value;
  final normalized = value?.toString().trim().toLowerCase();
  if (normalized == '1' || normalized == 'true') return true;
  if (normalized == '0' || normalized == 'false') return false;
  return fallback;
}

class AdminMenuItem {
  const AdminMenuItem({
    required this.id,
    required this.categoryId,
    required this.name,
    this.description,
    required this.price,
    this.imageUrl,
    required this.isAvailable,
    required this.isActive,
    this.category,
  });

  final int id;
  final int categoryId;
  final String name;
  final String? description;
  final double price;
  final String? imageUrl;
  final bool isAvailable;
  final bool isActive;
  final AdminCategory? category;

  factory AdminMenuItem.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'];

    return AdminMenuItem(
      id: _asInt(json['id']),
      categoryId: _asInt(json['category_id']),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      imageUrl: json['image_url']?.toString(),
      isAvailable: _asBool(json['is_available']),
      isActive: _asBool(json['is_active']),
      category: categoryJson is Map<String, dynamic>
          ? AdminCategory.fromJson({
              ...categoryJson,
              'description': categoryJson['description'],
              'sort_order': categoryJson['sort_order'],
              'is_active': categoryJson['is_active'],
              'menu_items_count': categoryJson['menu_items_count'],
            })
          : null,
    );
  }
}
