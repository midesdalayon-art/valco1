import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/delivery_order.dart';
import '../../state/auth_controller.dart';
import '../../widgets/delivery/delivery_filter_tabs.dart';
import '../../widgets/delivery/delivery_order_card.dart';
import 'delivery_order_detail_screen.dart';
import 'delivery_ui.dart';

class DeliveryOrderListScreen extends StatefulWidget {
  const DeliveryOrderListScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<DeliveryOrderListScreen> createState() =>
      _DeliveryOrderListScreenState();
}

class _DeliveryOrderListScreenState extends State<DeliveryOrderListScreen> {
  static const _filters = <String>[
    'Assigned',
    'Accepted',
    'Picked Up',
    'On the Way',
    'Delivered',
    'Cancelled',
    'Today',
  ];

  final TextEditingController _searchController = TextEditingController();
  final Map<int, String> _lastStatuses = <int, String>{};

  List<DeliveryOrder> _orders = const [];
  String _selectedFilter = 'Assigned';
  String? _error;
  bool _isLoading = true;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _searchController.dispose();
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
      final orders = await widget.authController.apiService.fetchDeliveryOrders(
        token: token,
        status: _selectedFilter == 'Today'
            ? null
            : _selectedFilter.toLowerCase().replaceAll(' ', '_'),
        search: _searchController.text.trim(),
        todayOnly: _selectedFilter == 'Today',
      );

      if (!mounted) return;
      _emitAlerts(orders);
      setState(() {
        _orders = orders;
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

  void _emitAlerts(List<DeliveryOrder> orders) {
    for (final order in orders) {
      final previous = _lastStatuses[order.id];
      if (previous == null) {
        _lastStatuses[order.id] = order.deliveryStatus;
        if (order.deliveryStatus == 'assigned' && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('New delivery assigned: ${order.orderNumber}'),
            ),
          );
        }
        continue;
      }

      if (previous != order.deliveryStatus && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${order.orderNumber} updated to ${order.deliveryStatus.replaceAll('_', ' ')}.',
            ),
          ),
        );
      }

      _lastStatuses[order.id] = order.deliveryStatus;
    }
  }

  Future<void> _openOrder(DeliveryOrder order) async {
    debugPrint('Opening delivery order: ${order.id}');
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => DeliveryOrderDetailScreen(
          authController: widget.authController,
          orderId: order.id,
        ),
      ),
    );

    if (!mounted) return;

    if (result == 'delivered') {
      final messenger = ScaffoldMessenger.of(context);
      setState(() {
        _selectedFilter = 'Delivered';
      });
      await _load();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Delivery marked complete.')),
      );
      return;
    }

    if (result == 'accepted') {
      final messenger = ScaffoldMessenger.of(context);
      setState(() {
        _selectedFilter = 'Accepted';
      });
      await _load();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Delivery accepted.')),
      );
      return;
    }

    if (result == 'accept_conflict') {
      final messenger = ScaffoldMessenger.of(context);
      setState(() {
        _selectedFilter = 'Assigned';
      });
      await _load();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('This delivery was already taken.')),
      );
      return;
    }

    await _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: DeliveryUi.panelAlt,
            borderRadius: DeliveryUi.radiusLg,
            border: Border.all(color: DeliveryUi.border),
          ),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                onSubmitted: (_) => _load(),
                style: const TextStyle(color: DeliveryUi.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search by order number, customer, phone, or address',
                  hintStyle: const TextStyle(color: DeliveryUi.textMuted),
                  prefixIcon: const Icon(
                    Icons.search_outlined,
                    color: DeliveryUi.textMuted,
                  ),
                  suffixIcon: IconButton(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh, color: DeliveryUi.accentSoft),
                  ),
                  filled: true,
                  fillColor: DeliveryUi.panel,
                  border: OutlineInputBorder(
                    borderRadius: DeliveryUi.radiusMd,
                    borderSide: const BorderSide(color: DeliveryUi.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: DeliveryUi.radiusMd,
                    borderSide: const BorderSide(color: DeliveryUi.border),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DeliveryFilterTabs(
                filters: _filters,
                selectedFilter: _selectedFilter,
                onSelected: (filter) {
                  setState(() => _selectedFilter = filter);
                  _load();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: _isLoading && _orders.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _orders.isEmpty
              ? _StatePanel(
                  title: _isOffline(_error!) ? 'No internet connection' : 'Orders unavailable',
                  message: _friendlyMessage(_error!),
                  onRetry: _load,
                )
              : _orders.isEmpty
              ? _StatePanel(
                  title: 'No deliveries found',
                  message:
                      'Assigned, accepted, and completed deliveries will appear here once they match your filter.',
                  onRetry: _load,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: _orders.length,
                    itemBuilder: (context, index) {
                      final order = _orders[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DeliveryOrderCard(
                          order: order,
                          onTap: () => _openOrder(order),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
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
      return 'The rider delivery list is switching to the older order-based delivery flow. Please retry.';
    }
    if (message.length > 260) {
      return '${message.substring(0, 260).trim()}...';
    }
    return message;
  }
}

class _StatePanel extends StatelessWidget {
  const _StatePanel({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(20),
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
            const SizedBox(height: 14),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
