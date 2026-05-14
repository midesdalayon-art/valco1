class AdminOrder {
  const AdminOrder({
    required this.id,
    required this.orderNumber,
    this.queueNumber,
    this.userId,
    this.riderId,
    this.handledByUserId,
    this.lockedByUserId,
    this.source,
    this.orderType,
    this.fulfillmentType,
    this.customerName,
    this.guestName,
    this.guestPhone,
    this.pickupName,
    this.deliveryAddress,
    this.notes,
    required this.status,
    this.workflowStatus,
    this.workflowStatusLabel,
    this.deliveryStatus,
    this.preparationStatus,
    this.paymentStatus,
    this.paymentMethod,
    this.paymentReference,
    this.paymentAmount,
    this.paymentChangeAmount,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    this.orderedAt,
    this.createdAt,
    this.lockedAt,
    this.lockExpiresAt,
    this.completedAt,
    this.cancelledAt,
    this.user,
    this.rider,
    this.handledBy,
    this.lockedBy,
    this.proofOfDelivery,
    this.deliveryTimeline = const [],
    this.statusTimeline = const [],
    this.statusLogs = const [],
    this.items = const [],
    this.payments = const [],
    this.availableActions = const [],
    this.isLocked = false,
    this.isLockedByCurrentUser = false,
  });

  final int id;
  final String orderNumber;
  final int? queueNumber;
  final int? userId;
  final int? riderId;
  final int? handledByUserId;
  final int? lockedByUserId;
  final String? source;
  final String? orderType;
  final String? fulfillmentType;
  final String? customerName;
  final String? guestName;
  final String? guestPhone;
  final String? pickupName;
  final String? deliveryAddress;
  final String? notes;
  final String status;
  final String? workflowStatus;
  final String? workflowStatusLabel;
  final String? deliveryStatus;
  final String? preparationStatus;
  final String? paymentStatus;
  final String? paymentMethod;
  final String? paymentReference;
  final double? paymentAmount;
  final double? paymentChangeAmount;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final DateTime? orderedAt;
  final DateTime? createdAt;
  final DateTime? lockedAt;
  final DateTime? lockExpiresAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final AdminOrderPerson? user;
  final AdminOrderPerson? rider;
  final AdminOrderPerson? handledBy;
  final AdminOrderPerson? lockedBy;
  final AdminOrderProof? proofOfDelivery;
  final List<Map<String, dynamic>> deliveryTimeline;
  final List<Map<String, dynamic>> statusTimeline;
  final List<OrderStatusLogEntry> statusLogs;
  final List<AdminOrderItem> items;
  final List<AdminOrderPayment> payments;
  final List<String> availableActions;
  final bool isLocked;
  final bool isLockedByCurrentUser;

  String get displayCustomerName =>
      customerName ??
      pickupName ??
      guestName ??
      user?.name ??
      'Walk-in customer';

  bool get isLockedByAnotherUser => isLocked && !isLockedByCurrentUser;

  String get lockOwnerName => lockedBy?.name ?? 'another cashier';

  bool get isFinalizedForAdmin => status == 'paid' || status == 'completed';

  factory AdminOrder.fromJson(Map<String, dynamic> json) {
    return AdminOrder(
      id: json['id'] as int? ?? 0,
      orderNumber: json['order_number']?.toString() ?? '',
      queueNumber: json['queue_number'] as int?,
      userId: json['user_id'] as int?,
      riderId: json['rider_id'] as int?,
      handledByUserId: json['handled_by_user_id'] as int?,
      lockedByUserId: json['locked_by'] as int?,
      source: json['source']?.toString(),
      orderType: json['order_type']?.toString(),
      fulfillmentType:
          json['fulfillment_type']?.toString() ??
          json['order_type']?.toString(),
      customerName: json['customer_name']?.toString(),
      guestName: json['guest_name']?.toString(),
      guestPhone: json['guest_phone']?.toString(),
      pickupName: json['pickup_name']?.toString(),
      deliveryAddress: json['delivery_address']?.toString(),
      notes: json['notes']?.toString(),
      status: json['status']?.toString() ?? '',
      workflowStatus: json['workflow_status']?.toString(),
      workflowStatusLabel: json['workflow_status_label']?.toString(),
      deliveryStatus: json['delivery_status']?.toString(),
      preparationStatus: json['preparation_status']?.toString(),
      paymentStatus: json['payment_status']?.toString(),
      paymentMethod: json['payment_method']?.toString(),
      paymentReference: json['payment_reference']?.toString(),
      paymentAmount: _double(json['payment_amount']),
      paymentChangeAmount: _double(json['payment_change_amount']),
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '0') ?? 0,
      deliveryFee:
          double.tryParse(json['delivery_fee']?.toString() ?? '0') ?? 0,
      total: double.tryParse(json['total']?.toString() ?? '0') ?? 0,
      orderedAt: _date(json['ordered_at']),
      createdAt: _date(json['created_at']),
      lockedAt: _date(json['locked_at']),
      lockExpiresAt: _date(json['lock_expires_at']),
      completedAt: _date(json['completed_at']),
      cancelledAt: _date(json['cancelled_at']),
      user: json['user'] is Map<String, dynamic>
          ? AdminOrderPerson.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      rider: json['rider'] is Map<String, dynamic>
          ? AdminOrderPerson.fromJson(json['rider'] as Map<String, dynamic>)
          : null,
      handledBy: json['handled_by'] is Map<String, dynamic>
          ? AdminOrderPerson.fromJson(
              json['handled_by'] as Map<String, dynamic>,
            )
          : null,
      lockedBy: json['locked_by_user'] is Map<String, dynamic>
          ? AdminOrderPerson.fromJson(
              json['locked_by_user'] as Map<String, dynamic>,
            )
          : null,
      proofOfDelivery: json['proof_of_delivery'] is Map<String, dynamic>
          ? AdminOrderProof.fromJson(
              json['proof_of_delivery'] as Map<String, dynamic>,
            )
          : null,
      deliveryTimeline: json['delivery_timeline'] is List
          ? (json['delivery_timeline'] as List)
                .whereType<Map<String, dynamic>>()
                .toList()
          : const [],
      statusTimeline: json['status_timeline'] is List
          ? (json['status_timeline'] as List)
                .whereType<Map<String, dynamic>>()
                .toList()
          : const [],
      statusLogs: json['status_logs'] is List
          ? (json['status_logs'] as List)
                .whereType<Map<String, dynamic>>()
                .map(OrderStatusLogEntry.fromJson)
                .toList()
          : const [],
      items: json['items'] is List
          ? (json['items'] as List)
                .whereType<Map<String, dynamic>>()
                .map(AdminOrderItem.fromJson)
                .toList()
          : const [],
      payments: json['payments'] is List
          ? (json['payments'] as List)
                .whereType<Map<String, dynamic>>()
                .map(AdminOrderPayment.fromJson)
                .toList()
          : const [],
      availableActions: json['available_actions'] is List
          ? (json['available_actions'] as List)
                .map((value) => value.toString())
                .toList()
          : const [],
      isLocked: json['is_locked'] == true,
      isLockedByCurrentUser: json['is_locked_by_current_user'] == true,
    );
  }

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static double? _double(dynamic value) {
    if (value == null) return null;
    return double.tryParse(value.toString());
  }
}

class AdminOrderProof {
  const AdminOrderProof({
    this.note,
    this.photoUrl,
    this.receiverName,
    this.deliveredAt,
  });

  final String? note;
  final String? photoUrl;
  final String? receiverName;
  final DateTime? deliveredAt;

  factory AdminOrderProof.fromJson(Map<String, dynamic> json) {
    return AdminOrderProof(
      note: json['note']?.toString(),
      photoUrl: json['photo_url']?.toString(),
      receiverName: json['receiver_name']?.toString(),
      deliveredAt: AdminOrder._date(json['delivered_at']),
    );
  }
}

class AdminOrderPerson {
  const AdminOrderPerson({
    required this.id,
    required this.name,
    this.email,
    this.phone,
  });

  final int id;
  final String name;
  final String? email;
  final String? phone;

  factory AdminOrderPerson.fromJson(Map<String, dynamic> json) {
    return AdminOrderPerson(
      id: json['id'] as int? ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
    );
  }
}

class AdminOrderItem {
  const AdminOrderItem({
    required this.id,
    this.menuItemId,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.notes,
  });

  final int id;
  final int? menuItemId;
  final String itemName;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final String? notes;

  factory AdminOrderItem.fromJson(Map<String, dynamic> json) {
    return AdminOrderItem(
      id: json['id'] as int? ?? 0,
      menuItemId: json['menu_item_id'] as int?,
      itemName: json['item_name']?.toString() ?? '',
      quantity: json['quantity'] as int? ?? 0,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '0') ?? 0,
      lineTotal: double.tryParse(json['line_total']?.toString() ?? '0') ?? 0,
      notes: json['notes']?.toString(),
    );
  }
}

class AdminOrderPayment {
  const AdminOrderPayment({
    required this.id,
    required this.method,
    required this.status,
    required this.amount,
    this.referenceNumber,
    this.cashReceived,
    this.changeAmount,
    this.paidAt,
    this.createdAt,
  });

  final int id;
  final String method;
  final String status;
  final double amount;
  final String? referenceNumber;
  final double? cashReceived;
  final double? changeAmount;
  final DateTime? paidAt;
  final DateTime? createdAt;

  factory AdminOrderPayment.fromJson(Map<String, dynamic> json) {
    return AdminOrderPayment(
      id: json['id'] as int? ?? 0,
      method: json['method']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      referenceNumber: json['reference_number']?.toString(),
      cashReceived: AdminOrder._double(json['cash_received']),
      changeAmount: AdminOrder._double(json['change_amount']),
      paidAt: AdminOrder._date(json['paid_at']),
      createdAt: AdminOrder._date(json['created_at']),
    );
  }
}

class OrderStatusLogEntry {
  const OrderStatusLogEntry({
    required this.id,
    required this.orderId,
    this.changedBy,
    this.changedByName,
    this.role,
    this.oldStatus,
    this.newStatus,
    this.oldWorkflowStatus,
    this.newWorkflowStatus,
    this.remarks,
    this.timestamp,
  });

  final int id;
  final int orderId;
  final int? changedBy;
  final String? changedByName;
  final String? role;
  final String? oldStatus;
  final String? newStatus;
  final String? oldWorkflowStatus;
  final String? newWorkflowStatus;
  final String? remarks;
  final DateTime? timestamp;

  factory OrderStatusLogEntry.fromJson(Map<String, dynamic> json) {
    return OrderStatusLogEntry(
      id: json['id'] as int? ?? 0,
      orderId: json['order_id'] as int? ?? 0,
      changedBy: json['changed_by'] as int?,
      changedByName: json['changed_by_name']?.toString(),
      role: json['role']?.toString(),
      oldStatus: (json['old_status'] ?? json['from_status'])?.toString(),
      newStatus: (json['new_status'] ?? json['to_status'])?.toString(),
      oldWorkflowStatus: json['old_workflow_status']?.toString(),
      newWorkflowStatus: json['new_workflow_status']?.toString(),
      remarks: json['remarks']?.toString(),
      timestamp: AdminOrder._date(json['timestamp']),
    );
  }
}
