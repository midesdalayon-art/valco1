class CashierShiftData {
  const CashierShiftData({
    required this.cashier,
    required this.shiftDate,
    required this.shiftStartTime,
    required this.ordersHandled,
    required this.salesTotal,
    required this.paymentBreakdown,
    required this.recentTransactions,
    required this.actionsLogged,
  });

  final CashierShiftPerson cashier;
  final String shiftDate;
  final DateTime? shiftStartTime;
  final int ordersHandled;
  final double salesTotal;
  final List<CashierShiftPaymentBreakdown> paymentBreakdown;
  final List<CashierShiftTransaction> recentTransactions;
  final int actionsLogged;

  factory CashierShiftData.fromJson(Map<String, dynamic> json) {
    return CashierShiftData(
      cashier: CashierShiftPerson.fromJson(
        json['cashier'] as Map<String, dynamic>? ?? const {},
      ),
      shiftDate: json['shift_date']?.toString() ?? '',
      shiftStartTime: _date(json['shift_start_time']),
      ordersHandled:
          int.tryParse(json['orders_handled']?.toString() ?? '0') ?? 0,
      salesTotal: double.tryParse(json['sales_total']?.toString() ?? '0') ?? 0,
      paymentBreakdown: json['payment_breakdown'] is List
          ? (json['payment_breakdown'] as List)
                .whereType<Map<String, dynamic>>()
                .map(CashierShiftPaymentBreakdown.fromJson)
                .toList()
          : const [],
      recentTransactions: json['recent_transactions'] is List
          ? (json['recent_transactions'] as List)
                .whereType<Map<String, dynamic>>()
                .map(CashierShiftTransaction.fromJson)
                .toList()
          : const [],
      actionsLogged:
          int.tryParse(json['actions_logged']?.toString() ?? '0') ?? 0,
    );
  }

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

class CashierShiftPerson {
  const CashierShiftPerson({
    required this.id,
    required this.name,
    this.email,
    this.phone,
  });

  final int id;
  final String name;
  final String? email;
  final String? phone;

  factory CashierShiftPerson.fromJson(Map<String, dynamic> json) {
    return CashierShiftPerson(
      id: json['id'] as int? ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
    );
  }
}

class CashierShiftPaymentBreakdown {
  const CashierShiftPaymentBreakdown({
    required this.method,
    required this.totalAmount,
    required this.totalCount,
  });

  final String method;
  final double totalAmount;
  final int totalCount;

  factory CashierShiftPaymentBreakdown.fromJson(Map<String, dynamic> json) {
    return CashierShiftPaymentBreakdown(
      method: json['method']?.toString() ?? '',
      totalAmount:
          double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0,
      totalCount: int.tryParse(json['total_count']?.toString() ?? '0') ?? 0,
    );
  }
}

class CashierShiftTransaction {
  const CashierShiftTransaction({
    required this.orderId,
    required this.orderNumber,
    required this.amount,
    required this.paymentType,
    this.paidAt,
  });

  final int orderId;
  final String orderNumber;
  final double amount;
  final String paymentType;
  final DateTime? paidAt;

  factory CashierShiftTransaction.fromJson(Map<String, dynamic> json) {
    return CashierShiftTransaction(
      orderId: json['order_id'] as int? ?? 0,
      orderNumber: json['order_number']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      paymentType: json['payment_type']?.toString() ?? '',
      paidAt: _date(json['paid_at']),
    );
  }

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
