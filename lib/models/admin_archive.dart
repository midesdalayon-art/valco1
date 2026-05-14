class AdminArchiveOverview {
  const AdminArchiveOverview({
    required this.orders,
    required this.menuItems,
    required this.users,
  });

  final List<AdminArchivedOrder> orders;
  final List<AdminArchivedMenuItem> menuItems;
  final List<AdminArchivedStaffUser> users;

  factory AdminArchiveOverview.fromJson(Map<String, dynamic> json) {
    return AdminArchiveOverview(
      orders: json['orders'] is List
          ? (json['orders'] as List)
                .whereType<Map<String, dynamic>>()
                .map(AdminArchivedOrder.fromJson)
                .toList()
          : const [],
      menuItems: json['menu_items'] is List
          ? (json['menu_items'] as List)
                .whereType<Map<String, dynamic>>()
                .map(AdminArchivedMenuItem.fromJson)
                .toList()
          : const [],
      users: (json['users'] ?? json['staff']) is List
          ? ((json['users'] ?? json['staff']) as List)
                .whereType<Map<String, dynamic>>()
                .map(AdminArchivedStaffUser.fromJson)
                .toList()
          : const [],
    );
  }
}

class AdminArchivedOrder {
  const AdminArchivedOrder({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.orderType,
    required this.totalAmount,
    required this.finalStatus,
    required this.paymentStatus,
    this.dateOrdered,
    this.dateArchived,
    required this.archivedBy,
    required this.reasonArchived,
  });

  final int id;
  final String orderNumber;
  final String customerName;
  final String orderType;
  final double totalAmount;
  final String finalStatus;
  final String paymentStatus;
  final DateTime? dateOrdered;
  final DateTime? dateArchived;
  final String archivedBy;
  final String reasonArchived;

  factory AdminArchivedOrder.fromJson(Map<String, dynamic> json) {
    return AdminArchivedOrder(
      id: _asInt(json['id']),
      orderNumber: json['order_number']?.toString() ?? '',
      customerName: json['customer_name']?.toString() ?? 'Walk-in customer',
      orderType: json['order_type']?.toString() ?? '',
      totalAmount: _asDouble(json['total_amount']),
      finalStatus: json['final_status']?.toString() ?? '',
      paymentStatus: json['payment_status']?.toString() ?? '',
      dateOrdered: _asDate(json['date_ordered']),
      dateArchived: _asDate(json['date_archived']),
      archivedBy: json['archived_by']?.toString() ?? 'System',
      reasonArchived: json['reason_archived']?.toString() ?? '',
    );
  }
}

class AdminArchivedMenuItem {
  const AdminArchivedMenuItem({
    required this.id,
    required this.itemName,
    required this.category,
    required this.price,
    required this.availabilityBeforeArchive,
    this.dateArchived,
    required this.archivedBy,
    required this.reasonArchived,
  });

  final int id;
  final String itemName;
  final String category;
  final double price;
  final bool availabilityBeforeArchive;
  final DateTime? dateArchived;
  final String archivedBy;
  final String reasonArchived;

  factory AdminArchivedMenuItem.fromJson(Map<String, dynamic> json) {
    return AdminArchivedMenuItem(
      id: _asInt(json['id']),
      itemName: json['item_name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Uncategorized',
      price: _asDouble(json['price']),
      availabilityBeforeArchive:
          _asBool(json['availability_before_archive'], fallback: false),
      dateArchived: _asDate(json['date_archived']),
      archivedBy: json['archived_by']?.toString() ?? 'System',
      reasonArchived: json['reason_archived']?.toString() ?? '',
    );
  }
}

class AdminArchivedStaffUser {
  const AdminArchivedStaffUser({
    required this.id,
    required this.staffName,
    required this.role,
    required this.email,
    this.phone,
    this.createdAt,
    this.lastActiveDate,
    this.lastOrderDate,
    this.dateArchived,
    required this.archivedBy,
    required this.reasonArchived,
    this.statusBeforeArchive,
  });

  final int id;
  final String staffName;
  final String role;
  final String email;
  final String? phone;
  final DateTime? createdAt;
  final DateTime? lastActiveDate;
  final DateTime? lastOrderDate;
  final DateTime? dateArchived;
  final String archivedBy;
  final String reasonArchived;
  final String? statusBeforeArchive;

  bool get isCustomer => role.trim().toLowerCase() == 'customer';

  factory AdminArchivedStaffUser.fromJson(Map<String, dynamic> json) {
    return AdminArchivedStaffUser(
      id: _asInt(json['id']),
      staffName:
          json['user_name']?.toString() ?? json['staff_name']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      createdAt: _asDate(json['created_at']),
      lastActiveDate: _asDate(json['last_active_date']),
      lastOrderDate: _asDate(json['last_order_date']),
      dateArchived: _asDate(json['date_archived']),
      archivedBy: json['archived_by']?.toString() ?? 'System',
      reasonArchived: json['reason_archived']?.toString() ?? '',
      statusBeforeArchive: json['status_before_archive']?.toString(),
    );
  }
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _asDouble(dynamic value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

bool _asBool(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  final normalized = value?.toString().trim().toLowerCase();
  if (normalized == '1' || normalized == 'true') return true;
  if (normalized == '0' || normalized == 'false') return false;
  return fallback;
}

DateTime? _asDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
