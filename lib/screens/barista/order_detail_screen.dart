import 'package:flutter/material.dart';

import '../../models/barista_order.dart';
import '../../state/auth_controller.dart';
import '../../widgets/barista/item_tile.dart';
import '../../widgets/barista/status_badge.dart';
import 'item_detail_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.authController,
    required this.orderId,
  });

  final AuthController authController;
  final int orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  BaristaOrder? _order;
  String? _error;
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final order = await widget.authController.apiService.getBaristaOrder(
        token,
        widget.orderId,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _order = order;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _advanceOrder() async {
    final token = widget.authController.token;
    final order = _order;
    if (token == null || token.isEmpty || order == null) {
      return;
    }

    if (order.status == 'ready' || order.status == 'completed') {
      return;
    }

    final nextStatus = order.status == 'paid' ? 'preparing' : 'ready';

    setState(() {
      _isSubmitting = true;
    });

    try {
      final updated = await widget.authController.apiService.updateOrderStatus(
        token,
        order.id,
        nextStatus,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _order = updated;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;

    return Scaffold(
      appBar: AppBar(title: Text('Order #${widget.orderId}')),
      body: _isLoading && order == null
          ? const Center(child: CircularProgressIndicator())
          : order == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _error ?? 'Unable to load order.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Order #${order.id}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.headlineSmall,
                                      ),
                                    ),
                                    StatusBadge(status: order.status),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _formatType(order.type),
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Created ${order.createdAt.toLocal()}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ...order.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ItemTile(
                              item: item,
                              isReady: item.isReady,
                              onToggle: null,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ItemDetailScreen(item: item),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed:
                          _isSubmitting ||
                              order.status == 'ready' ||
                              order.status == 'completed'
                          ? null
                          : _advanceOrder,
                      child: Text(switch (order.status) {
                        'paid' => 'Start Order',
                        'preparing' => 'Mark Ready',
                        'ready' => 'Order Ready',
                        'completed' => 'Order Completed',
                        _ => 'Update Order',
                      }),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  String _formatType(String value) {
    return value
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}
