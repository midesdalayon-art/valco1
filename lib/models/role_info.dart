class RoleInfo {
  const RoleInfo({required this.id, required this.name, required this.slug});

  final int id;
  final String name;
  final String slug;

  factory RoleInfo.fromJson(Map<String, dynamic> json) {
    return RoleInfo(
      id: _int(json['id']),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
    );
  }

  static int _int(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
