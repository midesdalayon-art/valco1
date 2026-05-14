import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/admin_dashboard.dart';
import '../../models/admin_order.dart';
import '../../services/api_service.dart';

class AdminDashboardRequest {
  const AdminDashboardRequest({
    required this.apiService,
    required this.token,
    required this.selectedDate,
    required this.period,
    required this.orderFilter,
    required this.orderLimit,
    required this.orderOffset,
  });

  final ApiService apiService;
  final String token;
  final DateTime selectedDate;
  final String period;
  final String orderFilter;
  final int orderLimit;
  final int orderOffset;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is AdminDashboardRequest &&
        identical(apiService, other.apiService) &&
        token == other.token &&
        selectedDate == other.selectedDate &&
        period == other.period &&
        orderFilter == other.orderFilter &&
        orderLimit == other.orderLimit &&
        orderOffset == other.orderOffset;
  }

  @override
  int get hashCode => Object.hash(
    identityHashCode(apiService),
    token,
    selectedDate,
    period,
    orderFilter,
    orderLimit,
    orderOffset,
  );
}

class AdminDashboardSalesData {
  const AdminDashboardSalesData({
    required this.points,
    required this.period,
    required this.peakHourLabel,
    required this.previousTotal,
  });

  final List<AdminDashboardSalesPoint> points;
  final String period;
  final String peakHourLabel;
  final double previousTotal;
}

final dashboardBundleProvider = FutureProvider.autoDispose
    .family<AdminDashboard, AdminDashboardRequest>((ref, request) async {
      return request.apiService.fetchAdminDashboard(
        request.token,
        date: _dateOnly(request.selectedDate),
        period: request.period,
      );
    });

final kpiProvider = FutureProvider.autoDispose
    .family<AdminDashboardSummary, AdminDashboardRequest>((ref, request) async {
      return (await ref.watch(dashboardBundleProvider(request).future)).summary;
    });

final alertsProvider = FutureProvider.autoDispose
    .family<List<AdminDashboardAlert>, AdminDashboardRequest>((
      ref,
      request,
    ) async {
      final dashboard = await ref.watch(
        dashboardBundleProvider(request).future,
      );
      return dashboard.alerts;
    });

final salesProvider = FutureProvider.autoDispose
    .family<AdminDashboardSalesData, AdminDashboardRequest>((
      ref,
      request,
    ) async {
      final dashboard = await ref.watch(
        dashboardBundleProvider(request).future,
      );
      return AdminDashboardSalesData(
        points: dashboard.salesTrend,
        period: request.period,
        peakHourLabel: dashboard.insights.peakHourLabel,
        previousTotal: dashboard.summary.previousPeriodSalesTotal,
      );
    });

final activityProvider = FutureProvider.autoDispose
    .family<List<AdminDashboardActivityItem>, AdminDashboardRequest>((
      ref,
      request,
    ) async {
      final dashboard = await ref.watch(
        dashboardBundleProvider(request).future,
      );
      return dashboard.activityFeed.take(10).toList(growable: false);
    });

final ordersProvider = FutureProvider.autoDispose
    .family<List<AdminOrder>, AdminDashboardRequest>((ref, request) async {
      final dashboard = await ref.watch(
        dashboardBundleProvider(request).future,
      );
      final filtered = _filteredRecentOrders(
        dashboard.recentOrders,
        selectedDate: request.selectedDate,
        recentOrdersFilter: request.orderFilter,
      );

      final offset = request.orderOffset.clamp(0, filtered.length);
      final end = (offset + request.orderLimit).clamp(0, filtered.length);
      return filtered.sublist(offset, end);
    });

List<AdminOrder> _filteredRecentOrders(
  List<AdminOrder> orders, {
  required DateTime selectedDate,
  required String recentOrdersFilter,
}) {
  final selectedLocalDate = selectedDate.toLocal();
  return orders
      .where((order) {
        final orderedAt = order.orderedAt?.toLocal();
        if (orderedAt == null) return false;

        switch (recentOrdersFilter) {
          case 'week':
            final weekStart = selectedDate.toLocal().subtract(
              Duration(days: selectedDate.weekday - 1),
            );
            final weekStartDate = DateTime(
              weekStart.year,
              weekStart.month,
              weekStart.day,
            );
            final weekEndDate = weekStartDate.add(const Duration(days: 7));
            return !orderedAt.isBefore(weekStartDate) &&
                orderedAt.isBefore(weekEndDate);
          case 'custom':
            return orderedAt.year == selectedDate.year &&
                orderedAt.month == selectedDate.month &&
                orderedAt.day == selectedDate.day;
          case 'today':
          default:
            return orderedAt.year == selectedLocalDate.year &&
                orderedAt.month == selectedLocalDate.month &&
                orderedAt.day == selectedLocalDate.day;
        }
      })
      .toList(growable: false);
}

String _dateOnly(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
