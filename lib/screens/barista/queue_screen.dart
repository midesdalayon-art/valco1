import 'package:flutter/material.dart';

import '../../models/barista_order.dart';
import '../../state/auth_controller.dart';
import '../../widgets/barista/order_card.dart';
import 'order_detail_screen.dart';

class QueueScreen extends StatefulWidget {
  const QueueScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  List<BaristaOrder> _orders = const [];
  String? _error;
  bool _isLoading = true;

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
      final orders = await widget.authController.apiService.getBaristaQueue(
        token,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _orders = orders
            .where(
              (order) => order.status == 'paid' || order.status == 'preparing',
            )
            .toList();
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

  Future<void> _openOrder(BaristaOrder order) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(
          authController: widget.authController,
          orderId: order.id,
        ),
      ),
    );

    if (mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _orders.isEmpty) {
      return _QueueMessage(message: _error!, onRetry: _load);
    }

    if (_orders.isEmpty) {
      return _QueueMessage(
        message: 'No barista orders are waiting right now.',
        onRetry: _load,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) {
          final order = _orders[index];
          return OrderCard(order: order, onTap: () => _openOrder(order));
        },
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemCount: _orders.length,
      ),
    );
  }
}

class _QueueMessage extends StatelessWidget {
  const _QueueMessage({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
