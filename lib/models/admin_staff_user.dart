import 'role_info.dart';

class AdminStaffUser {
  const AdminStaffUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.isActive,
    this.role,
    this.createdAt,
    this.lastOrderDate,
    this.archivedAt,
    this.statusBeforeArchive,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final bool isActive;
  final RoleInfo? role;
  final DateTime? createdAt;
  final DateTime? lastOrderDate;
  final DateTime? archivedAt;
  final String? statusBeforeArchive;

  bool get isCustomer => role?.slug == 'customer';
  bool get isArchived => archivedAt != null;
  String get accountStatus {
    if (isArchived) return 'Archived';
    return isActive ? 'Active' : 'Deactivated';
  }

  factory AdminStaffUser.fromJson(Map<String, dynamic> json) {
    final roleJson = json['role'];

    return AdminStaffUser(
      id: json['id'] as int? ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      isActive: _bool(json['is_active'], fallback: true),
      role: roleJson is Map<String, dynamic>
          ? RoleInfo.fromJson(roleJson)
          : null,
      createdAt: _date(json['created_at']),
      lastOrderDate: _date(json['last_order_date']),
      archivedAt: _date(json['archived_at'] ?? json['date_archived']),
      statusBeforeArchive: json['status_before_archive']?.toString(),
    );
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

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

class AdminStaffData {
  const AdminStaffData({
    required this.users,
    required this.roles,
    required this.staffRoles,
    this.archivedUsers = const [],
  });

  final List<AdminStaffUser> users;
  final List<RoleInfo> roles;
  final List<RoleInfo> staffRoles;
  final List<AdminStaffUser> archivedUsers;
}
