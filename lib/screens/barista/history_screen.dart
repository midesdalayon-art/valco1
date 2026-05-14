import 'package:flutter/material.dart';

import '../../models/barista_order.dart';
import '../../state/auth_controller.dart';
import '../../widgets/barista/order_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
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
        status: 'completed',
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _orders = orders
            .where(
              (order) => order.status == 'ready' || order.status == 'completed',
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }

    if (_orders.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No ready orders for this shift yet.'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) {
          return OrderCard(order: _orders[index]);
        },
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemCount: _orders.length,
      ),
    );
  }
}
