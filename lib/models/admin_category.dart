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

class AdminCategory {
  const AdminCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    required this.sortOrder,
    required this.isActive,
    required this.menuItemsCount,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final int sortOrder;
  final bool isActive;
  final int menuItemsCount;

  factory AdminCategory.fromJson(Map<String, dynamic> json) {
    return AdminCategory(
      id: _asInt(json['id']),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString(),
      sortOrder: _asInt(json['sort_order']),
      isActive: _asBool(json['is_active']),
      menuItemsCount: _asInt(json['menu_items_count']),
    );
  }
}
