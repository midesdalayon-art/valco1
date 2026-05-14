import 'role_info.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.profilePhotoUrl,
    this.createdAt,
    this.role,
    required this.isActive,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? profilePhotoUrl;
  final DateTime? createdAt;
  final RoleInfo? role;
  final bool isActive;

  String get roleLabel => role?.name.isNotEmpty == true ? role!.name : 'Guest';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final role = _parseRole(json);

    return AuthUser(
      id: _int(json['id']),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      profilePhotoUrl: json['profile_photo_url']?.toString(),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'].toString()),
      role: role,
      isActive: _bool(json['is_active'], fallback: true),
    );
  }

  static RoleInfo? _parseRole(Map<String, dynamic> json) {
    final roleJson = json['role'];
    if (roleJson is Map) {
      return RoleInfo.fromJson(Map<String, dynamic>.from(roleJson));
    }

    if (roleJson is String && roleJson.trim().isNotEmpty) {
      final slug = roleJson.trim().toLowerCase();
      return RoleInfo(id: 0, name: roleJson.trim(), slug: slug);
    }

    final roleSlug = json['role_slug']?.toString().trim();
    final roleName = json['role_name']?.toString().trim();

    if ((roleSlug?.isNotEmpty ?? false) || (roleName?.isNotEmpty ?? false)) {
      final resolvedSlug = (roleSlug?.isNotEmpty ?? false)
          ? roleSlug!
          : roleName!.toLowerCase();
      final resolvedName = (roleName?.isNotEmpty ?? false)
          ? roleName!
          : resolvedSlug;

      return RoleInfo(id: 0, name: resolvedName, slug: resolvedSlug);
    }

    final rolesJson = json['roles'];
    if (rolesJson is List && rolesJson.isNotEmpty) {
      final firstRole = rolesJson.first;
      if (firstRole is Map) {
        return RoleInfo.fromJson(Map<String, dynamic>.from(firstRole));
      }
      if (firstRole is String && firstRole.trim().isNotEmpty) {
        final slug = firstRole.trim().toLowerCase();
        return RoleInfo(id: 0, name: firstRole.trim(), slug: slug);
      }
    }

    return null;
  }

  static int _int(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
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
}
