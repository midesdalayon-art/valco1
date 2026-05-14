class DeliveryDashboardData {
  const DeliveryDashboardData({
    required this.totalAssignedDeliveries,
    required this.pendingPickups,
    required this.activeDeliveries,
    required this.completedDeliveriesToday,
    required this.cancelledDeliveries,
    required this.todayDeliveryCount,
    required this.todayDeliveryFees,
    required this.alerts,
    this.generatedAt,
  });

  final int totalAssignedDeliveries;
  final int pendingPickups;
  final int activeDeliveries;
  final int completedDeliveriesToday;
  final int cancelledDeliveries;
  final int todayDeliveryCount;
  final double todayDeliveryFees;
  final List<DeliveryAlert> alerts;
  final DateTime? generatedAt;

  factory DeliveryDashboardData.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return DeliveryDashboardData(
      totalAssignedDeliveries:
          summary['total_assigned_deliveries'] as int? ?? 0,
      pendingPickups: summary['pending_pickups'] as int? ?? 0,
      activeDeliveries: summary['active_deliveries'] as int? ?? 0,
      completedDeliveriesToday:
          summary['completed_deliveries_today'] as int? ?? 0,
      cancelledDeliveries: summary['cancelled_deliveries'] as int? ?? 0,
      todayDeliveryCount: summary['today_delivery_count'] as int? ?? 0,
      todayDeliveryFees:
          double.tryParse(summary['today_delivery_fees']?.toString() ?? '0') ??
              0,
      alerts: json['alerts'] is List
          ? (json['alerts'] as List)
                .whereType<Map<String, dynamic>>()
                .map(DeliveryAlert.fromJson)
                .toList()
          : const [],
      generatedAt: json['generated_at'] == null
          ? null
          : DateTime.tryParse(json['generated_at'].toString()),
    );
  }
}

class DeliveryAlert {
  const DeliveryAlert({
    required this.type,
    required this.orderId,
    required this.message,
  });

  final String type;
  final int orderId;
  final String message;

  factory DeliveryAlert.fromJson(Map<String, dynamic> json) {
    return DeliveryAlert(
      type: json['type']?.toString() ?? '',
      orderId: json['order_id'] as int? ?? 0,
      message: json['message']?.toString() ?? '',
    );
  }
}
