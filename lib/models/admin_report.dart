class AdminReportData {
  const AdminReportData({
    required this.date,
    required this.dailySales,
    required this.orderSummary,
    required this.sourceSummary,
  });

  final String date;
  final DailySalesReport dailySales;
  final OrderSummaryReport orderSummary;
  final List<SourceSummaryItem> sourceSummary;

  factory AdminReportData.fromJson(Map<String, dynamic> json) {
    return AdminReportData(
      date: json['date']?.toString() ?? '',
      dailySales: DailySalesReport.fromJson(
        json['daily_sales'] as Map<String, dynamic>? ?? const {},
      ),
      orderSummary: OrderSummaryReport.fromJson(
        json['order_summary'] as Map<String, dynamic>? ?? const {},
      ),
      sourceSummary: json['source_summary'] is List
          ? (json['source_summary'] as List)
                .whereType<Map<String, dynamic>>()
                .map(SourceSummaryItem.fromJson)
                .toList()
          : const [],
    );
  }
}

class DailySalesReport {
  const DailySalesReport({
    required this.totalPaidSales,
    required this.paidOrdersCount,
  });

  final double totalPaidSales;
  final int paidOrdersCount;

  factory DailySalesReport.fromJson(Map<String, dynamic> json) {
    return DailySalesReport(
      totalPaidSales:
          double.tryParse(json['total_paid_sales']?.toString() ?? '0') ?? 0,
      paidOrdersCount: json['paid_orders_count'] as int? ?? 0,
    );
  }
}

class OrderSummaryReport {
  const OrderSummaryReport({
    required this.totalOrders,
    required this.pending,
    required this.paid,
    required this.preparing,
    required this.ready,
    required this.outForDelivery,
    required this.completed,
    required this.cancelled,
  });

  final int totalOrders;
  final int pending;
  final int paid;
  final int preparing;
  final int ready;
  final int outForDelivery;
  final int completed;
  final int cancelled;

  factory OrderSummaryReport.fromJson(Map<String, dynamic> json) {
    return OrderSummaryReport(
      totalOrders: json['total_orders'] as int? ?? 0,
      pending: json['pending'] as int? ?? 0,
      paid: json['paid'] as int? ?? 0,
      preparing: json['preparing'] as int? ?? 0,
      ready: json['ready'] as int? ?? 0,
      outForDelivery: json['out_for_delivery'] as int? ?? 0,
      completed: json['completed'] as int? ?? 0,
      cancelled: json['cancelled'] as int? ?? 0,
    );
  }
}

class SourceSummaryItem {
  const SourceSummaryItem({required this.source, required this.total});

  final String source;
  final int total;

  factory SourceSummaryItem.fromJson(Map<String, dynamic> json) {
    return SourceSummaryItem(
      source: json['source']?.toString() ?? '',
      total: json['total'] as int? ?? 0,
    );
  }
}
