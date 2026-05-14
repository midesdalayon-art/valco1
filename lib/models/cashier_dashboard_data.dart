class CashierDashboardData {
  const CashierDashboardData({
    required this.awaitingPaymentCount,
    required this.paidPreparingCount,
    required this.readyCount,
    required this.readyForRiderCount,
    required this.completedTodayCount,
    required this.salesTodayTotal,
  });

  final int awaitingPaymentCount;
  final int paidPreparingCount;
  final int readyCount;
  final int readyForRiderCount;
  final int completedTodayCount;
  final double salesTodayTotal;

  factory CashierDashboardData.fromJson(Map<String, dynamic> json) {
    return CashierDashboardData(
      awaitingPaymentCount:
          int.tryParse(json['awaiting_payment_count']?.toString() ?? '0') ?? 0,
      paidPreparingCount:
          int.tryParse(json['paid_preparing_count']?.toString() ?? '0') ?? 0,
      readyCount: int.tryParse(json['ready_count']?.toString() ?? '0') ?? 0,
      readyForRiderCount:
          int.tryParse(json['ready_for_rider_count']?.toString() ?? '0') ?? 0,
      completedTodayCount:
          int.tryParse(json['completed_today_count']?.toString() ?? '0') ?? 0,
      salesTodayTotal:
          double.tryParse(json['sales_today_total']?.toString() ?? '0') ?? 0,
    );
  }
}
