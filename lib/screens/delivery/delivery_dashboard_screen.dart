import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/delivery_dashboard_data.dart';
import '../../state/auth_controller.dart';
import 'delivery_ui.dart';

class DeliveryDashboardScreen extends StatefulWidget {
  const DeliveryDashboardScreen({
    super.key,
    required this.authController,
    required this.onOpenOrders,
  });

  final AuthController authController;
  final VoidCallback onOpenOrders;

  @override
  State<DeliveryDashboardScreen> createState() =>
      _DeliveryDashboardScreenState();
}

class _DeliveryDashboardScreenState extends State<DeliveryDashboardScreen> {
  DeliveryDashboardData? _dashboard;
  String? _error;
  bool _isLoading = true;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) return;

    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final dashboard = await widget.authController.apiService
          .fetchDeliveryDashboard(token);
      if (!mounted) return;
      setState(() {
        _dashboard = dashboard;
        _error = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _dashboard == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _dashboard == null) {
      return _DashboardMessage(
        title: _isOffline(_error!) ? 'You are offline' : 'Dashboard unavailable',
        message: _friendlyMessage(_error!),
        onRetry: _load,
      );
    }

    final dashboard = _dashboard!;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricCard(
                title: 'Assigned',
                value: dashboard.totalAssignedDeliveries.toString(),
                tone: DeliveryUi.warning,
              ),
              _MetricCard(
                title: 'Pending Pickups',
                value: dashboard.pendingPickups.toString(),
                tone: DeliveryUi.info,
              ),
              _MetricCard(
                title: 'Active',
                value: dashboard.activeDeliveries.toString(),
                tone: DeliveryUi.accent,
              ),
              _MetricCard(
                title: 'Completed Today',
                value: dashboard.completedDeliveriesToday.toString(),
                tone: DeliveryUi.success,
              ),
              _MetricCard(
                title: 'Cancelled',
                value: dashboard.cancelledDeliveries.toString(),
                tone: DeliveryUi.danger,
              ),
              _MetricCard(
                title: 'Today Fees',
                value: 'PHP ${dashboard.todayDeliveryFees.toStringAsFixed(2)}',
                tone: DeliveryUi.accentSoft,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: DeliveryUi.panelAlt,
              borderRadius: DeliveryUi.radiusLg,
              border: Border.all(color: DeliveryUi.border),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live delivery board',
                        style: TextStyle(
                          color: DeliveryUi.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Track newly assigned jobs, ready pickups, and overdue runs with quick refresh support.',
                        style: TextStyle(
                          color: DeliveryUi.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: widget.onOpenOrders,
                  child: const Text('Open Orders'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Alerts',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: DeliveryUi.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          if (dashboard.alerts.isEmpty)
            const _DashboardMessage(
              title: 'No alerts right now',
              message: 'New assignments, ready pickups, and overdue deliveries will appear here.',
            )
          else
            ...dashboard.alerts.map(
              (alert) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: DeliveryUi.panelAlt,
                    borderRadius: DeliveryUi.radiusMd,
                    border: Border.all(color: DeliveryUi.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: DeliveryUi.statusTone(_mapAlertType(alert.type))
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          _iconForAlert(alert.type),
                          color: DeliveryUi.statusTone(_mapAlertType(alert.type)),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          alert.message,
                          style: const TextStyle(
                            color: DeliveryUi.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _isOffline(String message) {
    final text = message.toLowerCase();
    return text.contains('failed host lookup') ||
        text.contains('socket') ||
        text.contains('network');
  }

  String _friendlyMessage(String message) {
    final text = message.toLowerCase();
    if (text.contains('relation "deliveries" does not exist')) {
      return 'The rider delivery data is still using the older order flow. The app will retry using compatibility mode.';
    }
    if (message.length > 220) {
      return '${message.substring(0, 220).trim()}...';
    }
    return message;
  }

  IconData _iconForAlert(String type) {
    switch (type) {
      case 'new_delivery_assigned':
        return Icons.add_alert_outlined;
      case 'order_ready_for_pickup':
        return Icons.local_cafe_outlined;
      case 'delivery_cancelled':
        return Icons.cancel_outlined;
      case 'delivery_overdue':
        return Icons.timer_off_outlined;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  String _mapAlertType(String type) {
    switch (type) {
      case 'delivery_cancelled':
        return 'cancelled';
      case 'delivery_overdue':
        return 'assigned';
      case 'order_ready_for_pickup':
        return 'accepted';
      default:
        return 'assigned';
    }
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.tone,
  });

  final String title;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 190,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DeliveryUi.panelAlt,
        borderRadius: DeliveryUi.radiusLg,
        border: Border.all(color: DeliveryUi.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: DeliveryUi.textMuted,
              fontSize: 11,
              letterSpacing: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: tone,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage({
    required this.title,
    required this.message,
    this.onRetry,
  });

  final String title;
  final String message;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: DeliveryUi.panelAlt,
            borderRadius: DeliveryUi.radiusLg,
            border: Border.all(color: DeliveryUi.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DeliveryUi.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DeliveryUi.textSecondary,
                  height: 1.45,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 14),
                FilledButton(onPressed: onRetry, child: const Text('Retry')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
