import 'package:flutter/material.dart';

import '../models/admin_order.dart';
import '../state/auth_controller.dart';
import '../theme/app_theme.dart';
import 'account_screen.dart';
import 'login_screen.dart';

class CashierDashboardScreen extends StatefulWidget {
  const CashierDashboardScreen({super.key, required this.authController});

  static const routeName = '/cashier';

  final AuthController authController;

  @override
  State<CashierDashboardScreen> createState() => _CashierDashboardScreenState();
}

class _CashierDashboardScreenState extends State<CashierDashboardScreen> {
  late Future<List<AdminOrder>> _queueFuture;

  @override
  void initState() {
    super.initState();
    _queueFuture = _fetchQueue();
  }

  Future<List<AdminOrder>> _fetchQueue() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('You need to sign in again.');
    }

    return widget.authController.apiService.fetchStaffQueue(token);
  }

  Future<void> _refresh() async {
    final future = _fetchQueue();

    setState(() {
      _queueFuture = future;
    });

    await future;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user;

    if (!widget.authController.isAuthenticated || user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        }
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!widget.authController.isCashier) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(AccountScreen.routeName);
        }
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D0805),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B0705), Color(0xFF130B08), Color(0xFF090604)],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            color: AppTheme.gold,
            onRefresh: _refresh,
            child: FutureBuilder<List<AdminOrder>>(
              future: _queueFuture,
              builder: (context, snapshot) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  children: [
                    _CashierHero(
                      userName: user.name,
                      onRefresh: () => _refresh(),
                      onLogout: widget.authController.isBusy
                          ? null
                          : () async {
                              await widget.authController.logout();

                              if (context.mounted) {
                                Navigator.of(context).pushNamedAndRemoveUntil(
                                  '/',
                                  (route) => false,
                                );
                              }
                            },
                    ),
                    const SizedBox(height: 18),
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 80),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (snapshot.hasError)
                      _CashierMessageCard(
                        title: 'Dashboard unavailable',
                        message: snapshot.error.toString().replaceFirst(
                          'Exception: ',
                          '',
                        ),
                        actionLabel: 'Try Again',
                        onAction: () {
                          setState(() {
                            _queueFuture = _fetchQueue();
                          });
                        },
                      )
                    else ...[
                      _CashierSummaryGrid(
                        orders: snapshot.data ?? const [],
                        cashierName: user.name,
                      ),
                      const SizedBox(height: 18),
                      _CashierQueuePanel(orders: snapshot.data ?? const []),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CashierHero extends StatelessWidget {
  const _CashierHero({
    required this.userName,
    required this.onRefresh,
    required this.onLogout,
  });

  final String userName;
  final VoidCallback onRefresh;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A100B), Color(0xFF120A07)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0x18F5EDE0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 24,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x22100A07),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0x24D4A04A)),
                  ),
                  child: const Text(
                    'CASHIER DASHBOARD',
                    style: TextStyle(
                      color: Color(0xFFF2DFC1),
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Front counter view for $userName',
                  style: const TextStyle(
                    color: Color(0xFFF5EDE0),
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Track pending payments, active queue load, and recent order flow without opening the admin module.',
                  style: TextStyle(
                    color: Color(0xCCF5EDE0),
                    fontSize: 15,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
              FilledButton.icon(
                onPressed: onLogout,
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CashierSummaryGrid extends StatelessWidget {
  const _CashierSummaryGrid({required this.orders, required this.cashierName});

  final List<AdminOrder> orders;
  final String cashierName;

  @override
  Widget build(BuildContext context) {
    final activeQueue = orders
        .where((order) => order.status != 'completed')
        .length;
    final pendingPayment = orders
        .where((order) => order.status == 'pending_payment')
        .length;
    final inProduction = orders
        .where(
          (order) => {
            'paid',
            'preparing',
            'ready_for_handoff',
            'ready_for_rider',
            'rider_ready',
            'ready',
          }.contains(order.status),
        )
        .length;
    final completedToday = orders
        .where((order) => _isToday(order.completedAt))
        .length;
    final cashierOrders = orders
        .where((order) => order.source == 'cashier')
        .length;
    final cashierSales = orders
        .where(
          (order) => order.source == 'cashier' && _isToday(order.completedAt),
        )
        .fold<double>(0, (sum, order) => sum + order.total);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 980;
        final cardWidth = isWide ? (constraints.maxWidth - 24) / 3 : null;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _SummaryCard(
              width: cardWidth,
              icon: Icons.receipt_long_outlined,
              label: 'Active Queue',
              value: '$activeQueue',
              hint: 'Orders still moving through cashier or pickup flow',
            ),
            _SummaryCard(
              width: cardWidth,
              icon: Icons.payments_outlined,
              label: 'Pending Payment',
              value: '$pendingPayment',
              hint: 'Orders waiting for cashier confirmation',
            ),
            _SummaryCard(
              width: cardWidth,
              icon: Icons.local_cafe_outlined,
              label: 'In Progress',
              value: '$inProduction',
              hint: 'Paid, preparing, or ready orders in the queue',
            ),
            _SummaryCard(
              width: cardWidth,
              icon: Icons.task_alt_outlined,
              label: 'Completed Today',
              value: '$completedToday',
              hint: 'Orders finished today across the current queue feed',
            ),
            _SummaryCard(
              width: cardWidth,
              icon: Icons.point_of_sale_outlined,
              label: 'Cashier Orders',
              value: '$cashierOrders',
              hint: 'Orders tagged with the cashier source',
            ),
            _SummaryCard(
              width: cardWidth,
              icon: Icons.attach_money_outlined,
              label: 'Cashier Sales Today',
              value: _peso(cashierSales),
              hint: 'Completed cashier-source order value for today',
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
    this.width,
  });

  final IconData icon;
  final String label;
  final String value;
  final String hint;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF17100B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x18F5EDE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: const Color(0x22100A07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x26D4A04A)),
            ),
            child: Icon(icon, color: AppTheme.goldText),
          ),
          const SizedBox(height: 14),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xCCF5EDE0),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFFF5EDE0),
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hint,
            style: const TextStyle(
              color: Color(0xA6F5EDE0),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _CashierQueuePanel extends StatelessWidget {
  const _CashierQueuePanel({required this.orders});

  final List<AdminOrder> orders;

  @override
  Widget build(BuildContext context) {
    final urgentOrders = orders
        .where(
          (order) =>
              {'pending_payment', 'paid', 'preparing'}.contains(order.status),
        )
        .toList();
    final recentOrders = List<AdminOrder>.from(orders)
      ..sort((a, b) {
        final aTime = a.orderedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.orderedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF17100B),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0x18F5EDE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Queue Snapshot',
            style: TextStyle(
              color: Color(0xFFF5EDE0),
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use this as the cashier landing view for current workload and recent transactions.',
            style: TextStyle(
              color: Color(0xB3F5EDE0),
              fontSize: 14.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          _OrderListSection(
            title: 'Priority Orders',
            emptyMessage: 'No pending cashier work right now.',
            orders: urgentOrders.take(6).toList(growable: false),
          ),
          const SizedBox(height: 20),
          _OrderListSection(
            title: 'Recent Orders',
            emptyMessage: 'No orders available yet.',
            orders: recentOrders.take(8).toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _OrderListSection extends StatelessWidget {
  const _OrderListSection({
    required this.title,
    required this.emptyMessage,
    required this.orders,
  });

  final String title;
  final String emptyMessage;
  final List<AdminOrder> orders;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFFF2DFC1),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (orders.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF120A07),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x14F5EDE0)),
            ),
            child: Text(
              emptyMessage,
              style: const TextStyle(color: Color(0xB3F5EDE0), height: 1.5),
            ),
          )
        else
          ...orders.map(
            (order) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OrderRow(order: order),
            ),
          ),
      ],
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order});

  final AdminOrder order;

  @override
  Widget build(BuildContext context) {
    final customerName =
        order.pickupName ??
        order.guestName ??
        order.user?.name ??
        'Walk-in customer';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF120A07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x16F5EDE0)),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 240, maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.orderNumber,
                  style: const TextStyle(
                    color: Color(0xFFF5EDE0),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$customerName • ${_title(order.source ?? 'front counter')} • ${_title(order.orderType ?? 'walk-in')}',
                  style: const TextStyle(
                    color: Color(0xB3F5EDE0),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ordered ${_timeLabel(order.orderedAt)}',
                  style: const TextStyle(
                    color: Color(0x99F5EDE0),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusPill(label: _title(order.status)),
              _StatusPill(
                label: order.paymentStatus == null
                    ? 'No payment'
                    : _title(order.paymentStatus!),
              ),
              Text(
                _peso(order.total),
                style: const TextStyle(
                  color: Color(0xFFF2DFC1),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x22100A07),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x24D4A04A)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFF2DFC1),
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CashierMessageCard extends StatelessWidget {
  const _CashierMessageCard({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF17100B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x18F5EDE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFF5EDE0),
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              color: Color(0xB3F5EDE0),
              fontSize: 14.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

bool _isToday(DateTime? value) {
  if (value == null) return false;
  final now = DateTime.now();
  return value.year == now.year &&
      value.month == now.month &&
      value.day == now.day;
}

String _peso(double amount) {
  final fixed = amount.toStringAsFixed(2);
  final parts = fixed.split('.');
  final whole = parts.first;
  final buffer = StringBuffer();

  for (var i = 0; i < whole.length; i++) {
    final reverseIndex = whole.length - i;
    buffer.write(whole[i]);
    if (reverseIndex > 1 && reverseIndex % 3 == 1) {
      buffer.write(',');
    }
  }

  return 'PHP ${buffer.toString()}.${parts.last}';
}

String _title(String value) {
  if (value.isEmpty) return 'Unknown';
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _timeLabel(DateTime? value) {
  if (value == null) return 'just now';

  final local = value.toLocal();
  final hour = local.hour == 0
      ? 12
      : local.hour > 12
      ? local.hour - 12
      : local.hour;
  final minute = local.minute.toString().padLeft(2, '0');
  final meridiem = local.hour >= 12 ? 'PM' : 'AM';
  final month = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][local.month - 1];

  return '$month ${local.day}, $hour:$minute $meridiem';
}
