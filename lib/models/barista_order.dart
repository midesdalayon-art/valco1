import 'barista_item.dart';

class BaristaOrder {
  const BaristaOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    this.rawStatus,
    this.paymentStatus,
    this.preparationStatus,
    this.customerName,
    this.guestPhone,
    this.customerPhone,
    this.customerNotes,
    this.source,
    required this.type,
    required this.createdAt,
    this.preparationStartedAt,
    this.preparedAt,
    this.completedAt,
    required this.specialInstructions,
    this.items = const [],
  });

  final int id;
  final String orderNumber;
  final String status;
  final String? rawStatus;
  final String? paymentStatus;
  final String? preparationStatus;
  final String? customerName;
  final String? guestPhone;
  final String? customerPhone;
  final String? customerNotes;
  final String? source;
  final String type;
  final DateTime createdAt;
  final DateTime? preparationStartedAt;
  final DateTime? preparedAt;
  final DateTime? completedAt;
  final String specialInstructions;
  final List<BaristaItem> items;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  bool get allItemsReady =>
      items.isNotEmpty && items.every((item) => item.isReady);

  factory BaristaOrder.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'];

    return BaristaOrder(
      id: _int(json['id']),
      orderNumber: _string(json['order_number']),
      status: _string(json['status'], fallback: 'paid'),
      rawStatus: _string(
        json['raw_status'] ?? json['order_status'],
        fallback: '',
      ),
      paymentStatus: _string(json['payment_status'], fallback: ''),
      preparationStatus: _string(json['preparation_status'], fallback: ''),
      customerName: _string(json['customer_name'], fallback: ''),
      guestPhone: _string(
        json['guest_phone'] ?? json['customer_phone'],
        fallback: '',
      ),
      customerPhone: _string(
        json['customer_phone'] ?? json['guest_phone'],
        fallback: '',
      ),
      customerNotes: _string(
        json['customer_notes'] ?? json['special_instructions'],
        fallback: '',
      ),
      source: _string(json['source'], fallback: ''),
      type: _string(json['type'], fallback: 'pickup'),
      createdAt:
          _date(json['created_at']) ??
          _date(json['ordered_at']) ??
          DateTime.now(),
      preparationStartedAt: _date(json['preparation_started_at']),
      preparedAt: _date(json['prepared_at']),
      completedAt: _date(json['completed_at']),
      specialInstructions: _string(
        json['customer_notes'] ?? json['special_instructions'],
      ),
      items: itemsJson is List
          ? itemsJson
                .whereType<Map>()
                .map(
                  (item) =>
                      BaristaItem.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
    );
  }

  static int _int(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static String _string(dynamic value, {String fallback = ''}) {
    if (value == null) {
      return fallback;
    }

    final text = value.toString();
    return text == 'null' ? fallback : text;
  }
}
