import 'admin_order.dart';

class AdminDashboard {
  const AdminDashboard({
    required this.totalOrdersToday,
    required this.totalSalesToday,
    required this.averageOrderValueToday,
    required this.activeOrdersCount,
    required this.pendingOrdersCount,
    required this.preparingOrdersCount,
    required this.completedOrdersCount,
    required this.kioskOrdersCount,
    required this.summary,
    required this.salesTrend,
    required this.statusSummary,
    required this.statusBreakdownVisible,
    required this.sourceSummary,
    required this.paymentMethodSummary,
    required this.paymentBreakdownNote,
    required this.topSellingItems,
    required this.lowPerformingItems,
    required this.recentOrders,
    required this.alerts,
    required this.insights,
    required this.performance,
    required this.analytics,
    required this.meta,
    required this.activityFeed,
    required this.revenueGoal,
    required this.systemHealth,
    required this.selectedDate,
    required this.period,
  });

  final int totalOrdersToday;
  final double totalSalesToday;
  final double averageOrderValueToday;
  final int activeOrdersCount;
  final int pendingOrdersCount;
  final int preparingOrdersCount;
  final int completedOrdersCount;
  final int kioskOrdersCount;
  final AdminDashboardSummary summary;
  final List<AdminDashboardSalesPoint> salesTrend;
  final List<AdminDashboardCountItem> statusSummary;
  final bool statusBreakdownVisible;
  final List<AdminDashboardCountItem> sourceSummary;
  final List<AdminDashboardPaymentItem> paymentMethodSummary;
  final String paymentBreakdownNote;
  final List<AdminDashboardTopItem> topSellingItems;
  final List<AdminDashboardTopItem> lowPerformingItems;
  final List<AdminOrder> recentOrders;
  final List<AdminDashboardAlert> alerts;
  final AdminDashboardInsights insights;
  final AdminDashboardPerformance performance;
  final AdminDashboardAnalytics analytics;
  final AdminDashboardMeta meta;
  final List<AdminDashboardActivityItem> activityFeed;
  final AdminDashboardRevenueGoal revenueGoal;
  final AdminDashboardSystemHealth systemHealth;
  final DateTime? selectedDate;
  final String period;

  factory AdminDashboard.fromJson(Map<String, dynamic> json) {
    final summary = AdminDashboardSummary.fromJson(
      json['summary'] is Map<String, dynamic>
          ? json['summary'] as Map<String, dynamic>
          : const <String, dynamic>{},
    );

    return AdminDashboard(
      totalOrdersToday: summary.totalOrdersToday,
      totalSalesToday: summary.totalSalesToday,
      averageOrderValueToday: summary.averageOrderValueToday,
      activeOrdersCount: summary.activeOrdersCount,
      pendingOrdersCount: summary.pendingOrdersCount,
      preparingOrdersCount: summary.preparingOrdersCount,
      completedOrdersCount: summary.completedOrdersCount,
      kioskOrdersCount: summary.kioskOrdersCount,
      summary: summary,
      salesTrend: _decodeList(
        json['sales_trend'],
        AdminDashboardSalesPoint.fromJson,
      ),
      statusSummary: _decodeList(
        json['status_summary'],
        AdminDashboardCountItem.fromStatusJson,
      ),
      statusBreakdownVisible: json['status_breakdown_visible'] == true,
      sourceSummary: _decodeList(
        json['source_summary'],
        AdminDashboardCountItem.fromSourceJson,
      ),
      paymentMethodSummary: _decodeList(
        json['payment_method_summary'],
        AdminDashboardPaymentItem.fromJson,
      ),
      paymentBreakdownNote: json['payment_breakdown_note']?.toString() ?? '',
      topSellingItems: _decodeList(
        json['top_selling_items'],
        AdminDashboardTopItem.fromJson,
      ),
      lowPerformingItems: _decodeList(
        json['low_performing_items'],
        AdminDashboardTopItem.fromJson,
      ),
      recentOrders: _decodeList(json['recent_orders'], AdminOrder.fromJson),
      alerts: _decodeList(json['alerts'], AdminDashboardAlert.fromJson),
      insights: AdminDashboardInsights.fromJson(
        json['insights'] is Map<String, dynamic>
            ? json['insights'] as Map<String, dynamic>
            : const <String, dynamic>{},
      ),
      performance: AdminDashboardPerformance.fromJson(
        json['performance'] is Map<String, dynamic>
            ? json['performance'] as Map<String, dynamic>
            : const <String, dynamic>{},
      ),
      analytics: AdminDashboardAnalytics.fromJson(
        json['analytics'] is Map<String, dynamic>
            ? json['analytics'] as Map<String, dynamic>
            : const <String, dynamic>{},
      ),
      meta: AdminDashboardMeta.fromJson(
        json['meta'] is Map<String, dynamic>
            ? json['meta'] as Map<String, dynamic>
            : const <String, dynamic>{},
      ),
      activityFeed: _decodeList(
        json['activity_feed'],
        AdminDashboardActivityItem.fromJson,
      ),
      revenueGoal: AdminDashboardRevenueGoal.fromJson(
        json['revenue_goal'] is Map<String, dynamic>
            ? json['revenue_goal'] as Map<String, dynamic>
            : const <String, dynamic>{},
      ),
      systemHealth: AdminDashboardSystemHealth.fromJson(
        json['system_health'] is Map<String, dynamic>
            ? json['system_health'] as Map<String, dynamic>
            : const <String, dynamic>{},
      ),
      selectedDate: _date(json['selected_date']),
      period: json['period']?.toString() ?? 'day',
    );
  }

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static List<T> _decodeList<T>(
    dynamic value,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (value is! List) return const [];

    return value
        .whereType<Map<String, dynamic>>()
        .map(fromJson)
        .toList(growable: false);
  }
}

class AdminDashboardSummary {
  const AdminDashboardSummary({
    required this.totalOrdersToday,
    required this.totalSalesToday,
    required this.averageOrderValueToday,
    required this.activeOrdersCount,
    required this.pendingOrdersCount,
    required this.preparingOrdersCount,
    required this.completedOrdersCount,
    required this.kioskOrdersCount,
    required this.salesComparisonPercentage,
    required this.previousPeriodSalesTotal,
    required this.dineInOrdersCount,
    required this.takeoutOrdersCount,
    required this.deliveryOrdersCount,
    required this.alertCount,
  });

  final int totalOrdersToday;
  final double totalSalesToday;
  final double averageOrderValueToday;
  final int activeOrdersCount;
  final int pendingOrdersCount;
  final int preparingOrdersCount;
  final int completedOrdersCount;
  final int kioskOrdersCount;
  final double salesComparisonPercentage;
  final double previousPeriodSalesTotal;
  final int dineInOrdersCount;
  final int takeoutOrdersCount;
  final int deliveryOrdersCount;
  final int alertCount;

  factory AdminDashboardSummary.fromJson(Map<String, dynamic> json) {
    return AdminDashboardSummary(
      totalOrdersToday: json['total_orders_today'] as int? ?? 0,
      totalSalesToday:
          double.tryParse(json['total_sales_today']?.toString() ?? '0') ?? 0,
      averageOrderValueToday:
          double.tryParse(
            json['average_order_value_today']?.toString() ?? '0',
          ) ??
          0,
      activeOrdersCount: json['active_orders_count'] as int? ?? 0,
      pendingOrdersCount: json['pending_orders_count'] as int? ?? 0,
      preparingOrdersCount: json['preparing_orders_count'] as int? ?? 0,
      completedOrdersCount: json['completed_orders_count'] as int? ?? 0,
      kioskOrdersCount: json['kiosk_orders_count'] as int? ?? 0,
      salesComparisonPercentage:
          double.tryParse(
            json['sales_comparison_percentage']?.toString() ?? '0',
          ) ??
          0,
      previousPeriodSalesTotal:
          double.tryParse(
            json['previous_period_sales_total']?.toString() ?? '0',
          ) ??
          0,
      dineInOrdersCount: json['dine_in_orders_count'] as int? ?? 0,
      takeoutOrdersCount: json['takeout_orders_count'] as int? ?? 0,
      deliveryOrdersCount: json['delivery_orders_count'] as int? ?? 0,
      alertCount: json['alert_count'] as int? ?? 0,
    );
  }
}

class AdminDashboardSalesPoint {
  const AdminDashboardSalesPoint({
    required this.date,
    required this.label,
    required this.totalSales,
    required this.comparisonSales,
  });

  final String date;
  final String label;
  final double totalSales;
  final double comparisonSales;

  factory AdminDashboardSalesPoint.fromJson(Map<String, dynamic> json) {
    return AdminDashboardSalesPoint(
      date: json['date']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      totalSales: double.tryParse(json['total_sales']?.toString() ?? '0') ?? 0,
      comparisonSales:
          double.tryParse(json['comparison_total_sales']?.toString() ?? '0') ??
          0,
    );
  }
}

class AdminDashboardCountItem {
  const AdminDashboardCountItem({required this.key, required this.total});

  final String key;
  final int total;

  factory AdminDashboardCountItem.fromStatusJson(Map<String, dynamic> json) {
    return AdminDashboardCountItem(
      key: json['status']?.toString() ?? '',
      total: int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }

  factory AdminDashboardCountItem.fromSourceJson(Map<String, dynamic> json) {
    return AdminDashboardCountItem(
      key: json['source']?.toString() ?? '',
      total: int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }
}

class AdminDashboardTopItem {
  const AdminDashboardTopItem({
    required this.itemName,
    required this.quantitySold,
    required this.totalSales,
  });

  final String itemName;
  final int quantitySold;
  final double totalSales;

  factory AdminDashboardTopItem.fromJson(Map<String, dynamic> json) {
    return AdminDashboardTopItem(
      itemName: json['item_name']?.toString() ?? '',
      quantitySold: int.tryParse(json['quantity_sold']?.toString() ?? '0') ?? 0,
      totalSales: double.tryParse(json['total_sales']?.toString() ?? '0') ?? 0,
    );
  }
}

class AdminDashboardPaymentItem {
  const AdminDashboardPaymentItem({
    required this.method,
    required this.total,
    required this.sharePercentage,
  });

  final String method;
  final double total;
  final double sharePercentage;

  factory AdminDashboardPaymentItem.fromJson(Map<String, dynamic> json) {
    return AdminDashboardPaymentItem(
      method: json['method']?.toString() ?? '',
      total: double.tryParse(json['total']?.toString() ?? '0') ?? 0,
      sharePercentage:
          double.tryParse(json['share_percentage']?.toString() ?? '0') ?? 0,
    );
  }
}

class AdminDashboardAlert {
  const AdminDashboardAlert({
    required this.level,
    required this.message,
  });

  final String level;
  final String message;

  factory AdminDashboardAlert.fromJson(Map<String, dynamic> json) {
    return AdminDashboardAlert(
      level: json['level']?.toString() ?? 'info',
      message: json['message']?.toString() ?? '',
    );
  }
}

class AdminDashboardInsights {
  const AdminDashboardInsights({
    required this.peakHourLabel,
    required this.mostUsedPaymentMethod,
    required this.topCustomerName,
    required this.slowestOrderMinutes,
  });

  final String peakHourLabel;
  final String mostUsedPaymentMethod;
  final String topCustomerName;
  final double slowestOrderMinutes;

  factory AdminDashboardInsights.fromJson(Map<String, dynamic> json) {
    return AdminDashboardInsights(
      peakHourLabel: json['peak_hour_label']?.toString() ?? '',
      mostUsedPaymentMethod:
          json['most_used_payment_method']?.toString() ?? '',
      topCustomerName: json['top_customer_name']?.toString() ?? '',
      slowestOrderMinutes:
          double.tryParse(json['slowest_order_minutes']?.toString() ?? '0') ??
          0,
    );
  }
}

class AdminDashboardPerformance {
  const AdminDashboardPerformance({
    required this.averagePreparationMinutes,
    required this.averageWaitMinutes,
    required this.orderCompletionRate,
  });

  final double averagePreparationMinutes;
  final double averageWaitMinutes;
  final double orderCompletionRate;

  factory AdminDashboardPerformance.fromJson(Map<String, dynamic> json) {
    return AdminDashboardPerformance(
      averagePreparationMinutes:
          double.tryParse(
            json['average_preparation_minutes']?.toString() ?? '0',
          ) ??
          0,
      averageWaitMinutes:
          double.tryParse(json['average_wait_minutes']?.toString() ?? '0') ?? 0,
      orderCompletionRate:
          double.tryParse(json['order_completion_rate']?.toString() ?? '0') ??
          0,
    );
  }
}

class AdminDashboardAnalytics {
  const AdminDashboardAnalytics({
    required this.ready,
    required this.minimumCompletedOrders,
    required this.completedOrdersSampleSize,
    required this.message,
  });

  final bool ready;
  final int minimumCompletedOrders;
  final int completedOrdersSampleSize;
  final String message;

  factory AdminDashboardAnalytics.fromJson(Map<String, dynamic> json) {
    return AdminDashboardAnalytics(
      ready: json['ready'] == true,
      minimumCompletedOrders:
          int.tryParse(json['minimum_completed_orders']?.toString() ?? '0') ??
          0,
      completedOrdersSampleSize:
          int.tryParse(
            json['completed_orders_sample_size']?.toString() ?? '0',
          ) ??
          0,
      message: json['message']?.toString() ?? '',
    );
  }
}

class AdminDashboardMeta {
  const AdminDashboardMeta({
    required this.lastUpdatedAt,
    required this.autoRefreshSeconds,
  });

  final DateTime? lastUpdatedAt;
  final int autoRefreshSeconds;

  factory AdminDashboardMeta.fromJson(Map<String, dynamic> json) {
    return AdminDashboardMeta(
      lastUpdatedAt: DateTime.tryParse(
        json['last_updated_at']?.toString() ?? '',
      ),
      autoRefreshSeconds:
          int.tryParse(json['auto_refresh_seconds']?.toString() ?? '60') ?? 60,
    );
  }
}

class AdminDashboardActivityItem {
  const AdminDashboardActivityItem({
    required this.id,
    required this.actorName,
    required this.action,
    required this.message,
    required this.orderNumber,
    required this.createdAt,
  });

  final int id;
  final String actorName;
  final String action;
  final String message;
  final String orderNumber;
  final DateTime? createdAt;

  factory AdminDashboardActivityItem.fromJson(Map<String, dynamic> json) {
    return AdminDashboardActivityItem(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      actorName: json['actor_name']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      orderNumber: json['order_number']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

class AdminDashboardRevenueGoal {
  const AdminDashboardRevenueGoal({
    required this.ready,
    required this.target,
    required this.actual,
    required this.progressPercentage,
    required this.basisLabel,
  });

  final bool ready;
  final double target;
  final double actual;
  final double progressPercentage;
  final String basisLabel;

  factory AdminDashboardRevenueGoal.fromJson(Map<String, dynamic> json) {
    return AdminDashboardRevenueGoal(
      ready: json['ready'] == true,
      target: double.tryParse(json['target']?.toString() ?? '0') ?? 0,
      actual: double.tryParse(json['actual']?.toString() ?? '0') ?? 0,
      progressPercentage:
          double.tryParse(json['progress_percentage']?.toString() ?? '0') ?? 0,
      basisLabel: json['basis_label']?.toString() ?? '',
    );
  }
}

class AdminDashboardSystemHealth {
  const AdminDashboardSystemHealth({
    required this.status,
    required this.message,
    required this.reasons,
  });

  final String status;
  final String message;
  final List<String> reasons;

  factory AdminDashboardSystemHealth.fromJson(Map<String, dynamic> json) {
    final rawReasons = json['reasons'];
    return AdminDashboardSystemHealth(
      status: json['status']?.toString() ?? 'healthy',
      message: json['message']?.toString() ?? '',
      reasons: rawReasons is List
          ? rawReasons.map((item) => item.toString()).toList(growable: false)
          : const [],
    );
  }
}
