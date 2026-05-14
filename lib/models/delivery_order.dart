class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.deliveryId,
    required this.orderNumber,
    required this.customerName,
    this.customerPhone,
    this.deliveryAddress,
    required this.orderTotal,
    required this.subtotal,
    required this.deliveryFee,
    this.paymentStatus,
    this.paymentMethod,
    this.paymentReference,
    required this.isCod,
    this.orderStatus,
    required this.deliveryStatus,
    this.assignedTime,
    this.acceptedAt,
    this.pickedUpAt,
    this.onTheWayAt,
    this.deliveredAt,
    this.cancelledAt,
    this.estimatedDeliveryTime,
    this.specialDeliveryNotes,
    this.deliveryNotes,
    this.orderNotes,
    this.customer,
    this.assignedRider,
    this.proofOfDelivery,
    this.items = const [],
    this.timeline = const [],
    required this.isReadyForPickup,
    required this.canAccept,
    required this.canPickUp,
    required this.canMarkOnTheWay,
    required this.canMarkDelivered,
  });

  final int id;
  final int deliveryId;
  final String orderNumber;
  final String customerName;
  final String? customerPhone;
  final String? deliveryAddress;
  final double orderTotal;
  final double subtotal;
  final double deliveryFee;
  final String? paymentStatus;
  final String? paymentMethod;
  final String? paymentReference;
  final bool isCod;
  final String? orderStatus;
  final String deliveryStatus;
  final DateTime? assignedTime;
  final DateTime? acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? onTheWayAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final DateTime? estimatedDeliveryTime;
  final String? specialDeliveryNotes;
  final String? deliveryNotes;
  final String? orderNotes;
  final DeliveryPerson? customer;
  final DeliveryPerson? assignedRider;
  final DeliveryProof? proofOfDelivery;
  final List<DeliveryOrderItem> items;
  final List<DeliveryTimelinePoint> timeline;
  final bool isReadyForPickup;
  final bool canAccept;
  final bool canPickUp;
  final bool canMarkOnTheWay;
  final bool canMarkDelivered;

  bool get isCancelled => deliveryStatus == 'cancelled';
  bool get isDelivered => deliveryStatus == 'delivered';

  factory DeliveryOrder.fromJson(Map<String, dynamic> json) {
    return DeliveryOrder(
      id: json['id'] as int? ?? 0,
      deliveryId: json['delivery_id'] as int? ?? 0,
      orderNumber: json['order_number']?.toString() ?? '',
      customerName: json['customer_name']?.toString() ?? 'Customer',
      customerPhone: json['customer_phone']?.toString(),
      deliveryAddress: json['delivery_address']?.toString(),
      orderTotal: _double(json['order_total']),
      subtotal: _double(json['subtotal']),
      deliveryFee: _double(json['delivery_fee']),
      paymentStatus: json['payment_status']?.toString(),
      paymentMethod: json['payment_method']?.toString(),
      paymentReference: json['payment_reference']?.toString(),
      isCod: _bool(json['is_cod']),
      orderStatus: json['order_status']?.toString(),
      deliveryStatus: json['delivery_status']?.toString() ?? 'assigned',
      assignedTime: _date(json['assigned_time']),
      acceptedAt: _date(json['accepted_at']),
      pickedUpAt: _date(json['picked_up_at']),
      onTheWayAt: _date(json['on_the_way_at']),
      deliveredAt: _date(json['delivered_at']),
      cancelledAt: _date(json['cancelled_at']),
      estimatedDeliveryTime: _date(json['estimated_delivery_time']),
      specialDeliveryNotes: json['special_delivery_notes']?.toString(),
      deliveryNotes: json['delivery_notes']?.toString(),
      orderNotes: json['order_notes']?.toString(),
      customer: json['customer'] is Map<String, dynamic>
          ? DeliveryPerson.fromJson(json['customer'] as Map<String, dynamic>)
          : null,
      assignedRider: json['assigned_rider'] is Map<String, dynamic>
          ? DeliveryPerson.fromJson(
              json['assigned_rider'] as Map<String, dynamic>,
            )
          : null,
      proofOfDelivery: json['proof_of_delivery'] is Map<String, dynamic>
          ? DeliveryProof.fromJson(
              json['proof_of_delivery'] as Map<String, dynamic>,
            )
          : null,
      items: json['items'] is List
          ? (json['items'] as List)
                .whereType<Map<String, dynamic>>()
                .map(DeliveryOrderItem.fromJson)
                .toList()
          : const [],
      timeline: json['timeline'] is List
          ? (json['timeline'] as List)
                .whereType<Map<String, dynamic>>()
                .map(DeliveryTimelinePoint.fromJson)
                .toList()
          : const [],
      isReadyForPickup: _bool(json['is_ready_for_pickup']),
      canAccept: _bool(json['can_accept']),
      canPickUp: _bool(json['can_pick_up']),
      canMarkOnTheWay: _bool(json['can_mark_on_the_way']),
      canMarkDelivered: _bool(json['can_mark_delivered']),
    );
  }

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static double _double(dynamic value) {
    return double.tryParse(value?.toString() ?? '0') ?? 0;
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

class DeliveryPerson {
  const DeliveryPerson({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
  });

  final int id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;

  factory DeliveryPerson.fromJson(Map<String, dynamic> json) {
    return DeliveryPerson(
      id: json['id'] as int? ?? 0,
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      address: json['address']?.toString(),
    );
  }
}

class DeliveryProof {
  const DeliveryProof({this.note, this.photoUrl, this.receiverName});

  final String? note;
  final String? photoUrl;
  final String? receiverName;

  factory DeliveryProof.fromJson(Map<String, dynamic> json) {
    return DeliveryProof(
      note: json['note']?.toString(),
      photoUrl: json['photo_url']?.toString(),
      receiverName: json['receiver_name']?.toString(),
    );
  }
}

class DeliveryOrderItem {
  const DeliveryOrderItem({
    required this.id,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.notes,
  });

  final int id;
  final String itemName;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final String? notes;

  factory DeliveryOrderItem.fromJson(Map<String, dynamic> json) {
    return DeliveryOrderItem(
      id: json['id'] as int? ?? 0,
      itemName: json['item_name']?.toString() ?? '',
      quantity: json['quantity'] as int? ?? 0,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '0') ?? 0,
      lineTotal: double.tryParse(json['line_total']?.toString() ?? '0') ?? 0,
      notes: json['notes']?.toString(),
    );
  }
}

class DeliveryTimelinePoint {
  const DeliveryTimelinePoint({
    required this.status,
    required this.label,
    this.timestamp,
  });

  final String status;
  final String label;
  final DateTime? timestamp;

  factory DeliveryTimelinePoint.fromJson(Map<String, dynamic> json) {
    return DeliveryTimelinePoint(
      status: json['status']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      timestamp: json['timestamp'] == null
          ? null
          : DateTime.tryParse(json['timestamp'].toString()),
    );
  }
}
