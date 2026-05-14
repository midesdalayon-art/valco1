import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/admin_order.dart';
import '../models/cashier_dashboard_data.dart';
import '../models/cashier_shift_data.dart';
import '../models/menu_preview_item.dart';
import '../services/receipt_printer.dart';
import '../services/shift_report_printer.dart';
import '../state/auth_controller.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

enum CashierSection {
  newOrder('New Order', Icons.point_of_sale_outlined),
  orders('Order Queue', Icons.receipt_long_outlined),
  receipts('Receipts', Icons.print_outlined),
  shift('Shift Report', Icons.schedule_outlined),
  profile('Profile', Icons.person_outline);

  const CashierSection(this.label, this.icon);

  final String label;
  final IconData icon;
}

class CashierShellScreen extends StatefulWidget {
  const CashierShellScreen({super.key, required this.authController});

  static const routeName = '/cashier';

  final AuthController authController;

  @override
  State<CashierShellScreen> createState() => _CashierShellScreenState();
}

class _CashierShellScreenState extends State<CashierShellScreen> {
  CashierSection _currentSection = CashierSection.newOrder;
  bool _isSidebarCollapsed = false;

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user;
    const expandedSidebarWidth = 308.0;
    const collapsedSidebarWidth = 92.0;

    if (!widget.authController.isAuthenticated || user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        }
      });

      return const Scaffold(
        backgroundColor: _CashierUi.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!widget.authController.isCashier) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
        }
      });

      return const Scaffold(
        backgroundColor: _CashierUi.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1080;
    return Scaffold(
      backgroundColor: _CashierUi.background,
      drawer: isDesktop
          ? null
          : Drawer(
              backgroundColor: _CashierUi.background,
              child: _CashierSidebar(
                currentSection: _currentSection,
                onSelect: _handleSectionSelected,
                onLogout: _logout,
              ),
            ),
      body: Builder(
        builder: (context) {
          return SafeArea(
            child: Stack(
              children: [
                Row(
                  children: [
                    if (isDesktop) const SizedBox(width: collapsedSidebarWidth),
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                isDesktop ? 18 : 12,
                                isDesktop ? 16 : 12,
                                isDesktop ? 18 : 12,
                                isDesktop ? 18 : 16,
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final fillSection =
                                      _currentSection ==
                                          CashierSection.newOrder ||
                                      _currentSection ==
                                          CashierSection.orders ||
                                      _currentSection ==
                                          CashierSection.receipts ||
                                      _currentSection == CashierSection.shift;

                                  final maxWidth = isDesktop
                                      ? math.min(constraints.maxWidth, 1600.0)
                                      : constraints.maxWidth;
                                  final section = _buildSection();

                                  return Align(
                                    alignment: Alignment.topCenter,
                                    child: SizedBox(
                                      width: maxWidth,
                                      height: constraints.maxHeight,
                                      child: fillSection
                                          ? section
                                          : SingleChildScrollView(
                                              child: section,
                                            ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isDesktop)
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: 0,
                    width: _isSidebarCollapsed
                        ? collapsedSidebarWidth
                        : expandedSidebarWidth,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        boxShadow: _isSidebarCollapsed
                            ? const []
                            : const [
                                BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 24,
                                  offset: Offset(8, 0),
                                ),
                              ],
                      ),
                      child: _CashierSidebar(
                        currentSection: _currentSection,
                        onSelect: _handleSectionSelected,
                        onLogout: _logout,
                        collapsed: _isSidebarCollapsed,
                        onToggleCollapsed: _toggleSidebarCollapsed,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _handleSectionSelected(CashierSection section) {
    final navigator = Navigator.of(context);
    if (navigator.canPop() && MediaQuery.of(context).size.width < 1080) {
      navigator.pop();
    }

    setState(() {
      _currentSection = section;
    });
  }

  void _toggleSidebarCollapsed() {
    setState(() {
      _isSidebarCollapsed = !_isSidebarCollapsed;
    });
  }

  Future<void> _logout() async {
    await widget.authController.logout();

    if (!mounted) return;

    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  Widget _buildSection() {
    switch (_currentSection) {
      case CashierSection.newOrder:
        return _CashierNewOrderPage(authController: widget.authController);
      case CashierSection.orders:
        return _CashierOrdersPage(authController: widget.authController);
      case CashierSection.receipts:
        return _CashierReceiptsPage(authController: widget.authController);
      case CashierSection.shift:
        return _CashierShiftPage(authController: widget.authController);
      case CashierSection.profile:
        return _CashierProfilePage(
          authController: widget.authController,
          onLogout: _logout,
        );
    }
  }
}

class _CashierUi {
  static const background = Color(0xFF0F0906);
  static const border = Color(0x18F5EDE0);
  static const borderStrong = Color(0x2FD4A04A);
  static const textPrimary = Color(0xFFF5EDE0);
  static const textSecondary = Color(0xCCF5EDE0);
  static const textMuted = Color(0x99F5EDE0);
  static const accent = Color(0xFFD4A04A);
  static const accentSoft = Color(0xFFF6D79A);
  static const success = Color(0xFF7ED6A7);
  static const warning = Color(0xFFFFC86A);
  static const danger = Color(0xFFFF7A7A);
  static const inputSurface = Color(0xFFE7D8C2);
  static const inputSurfaceSoft = Color(0xFFDDCDB4);
  static const inputInk = Color(0xFF4A382A);
  static const inputHint = Color(0xFF6A594A);

  static BorderRadius get radiusLg => BorderRadius.circular(24);
  static BorderRadius get radiusMd => BorderRadius.circular(18);
  static BorderRadius get radiusSm => BorderRadius.circular(14);

  static List<BoxShadow> get shadowSoft => const [
    BoxShadow(color: Color(0x40000000), blurRadius: 28, offset: Offset(0, 12)),
  ];
}

class _CashierSidebar extends StatelessWidget {
  const _CashierSidebar({
    required this.currentSection,
    required this.onSelect,
    required this.onLogout,
    this.collapsed = false,
    this.onToggleCollapsed,
  });

  final CashierSection currentSection;
  final ValueChanged<CashierSection> onSelect;
  final Future<void> Function() onLogout;
  final bool collapsed;
  final VoidCallback? onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final primarySections = CashierSection.values
        .where((section) => section != CashierSection.profile)
        .toList();

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1C120D), Color(0xFF110906)],
        ),
        border: Border(right: BorderSide(color: _CashierUi.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isShortSidebar = constraints.maxHeight < 760;
          final isVeryShortSidebar = constraints.maxHeight < 660;
          final outerPadding = collapsed
              ? EdgeInsets.fromLTRB(
                  isVeryShortSidebar ? 6 : 8,
                  isVeryShortSidebar ? 10 : 12,
                  isVeryShortSidebar ? 6 : 8,
                  isVeryShortSidebar ? 10 : 12,
                )
              : EdgeInsets.fromLTRB(
                  16,
                  isShortSidebar ? 14 : 18,
                  16,
                  isShortSidebar ? 14 : 18,
                );

          return Scrollbar(
            thumbVisibility: constraints.maxHeight < 900,
            child: SingleChildScrollView(
              padding: outerPadding,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(
                    0,
                    constraints.maxHeight - outerPadding.vertical,
                  ),
                  maxWidth: constraints.maxWidth - outerPadding.horizontal,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: collapsed
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    if (onToggleCollapsed != null)
                      Align(
                        alignment: collapsed
                            ? Alignment.center
                            : Alignment.centerRight,
                        child: Tooltip(
                          message: collapsed
                              ? 'Expand Sidebar'
                              : 'Collapse Sidebar',
                          child: IconButton(
                            visualDensity: collapsed
                                ? VisualDensity.compact
                                : VisualDensity.standard,
                            constraints: BoxConstraints(
                              minWidth: collapsed ? 36 : 44,
                              minHeight: collapsed ? 36 : 44,
                            ),
                            padding: EdgeInsets.all(collapsed ? 6 : 8),
                            onPressed: onToggleCollapsed,
                            icon: Icon(
                              collapsed ? Icons.menu_open : Icons.menu,
                              color: _CashierUi.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    if (!collapsed)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(6, 2, 6, 10),
                        child: Text(
                          'Valco Cafe',
                          style: TextStyle(
                            color: _CashierUi.textPrimary,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            height: 1.05,
                          ),
                        ),
                      ),
                    SizedBox(
                      height: collapsed ? (isVeryShortSidebar ? 6 : 8) : 10,
                    ),
                    for (final section in primarySections)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: collapsed ? (isVeryShortSidebar ? 4 : 6) : 7,
                        ),
                        child: _SidebarItem(
                          label: section.label,
                          icon: section.icon,
                          selected: currentSection == section,
                          onTap: () => onSelect(section),
                          collapsed: collapsed,
                          compact: collapsed && isShortSidebar,
                        ),
                      ),
                    SizedBox(
                      height: collapsed ? (isVeryShortSidebar ? 10 : 12) : 18,
                    ),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(
                        collapsed ? (isVeryShortSidebar ? 6 : 8) : 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x66120A07),
                        borderRadius: _CashierUi.radiusMd,
                        border: Border.all(color: _CashierUi.border),
                      ),
                      child: Column(
                        children: [
                          _SidebarItem(
                            label: CashierSection.profile.label,
                            icon: CashierSection.profile.icon,
                            selected: currentSection == CashierSection.profile,
                            onTap: () => onSelect(CashierSection.profile),
                            collapsed: collapsed,
                            compact: collapsed && isShortSidebar,
                          ),
                          SizedBox(height: collapsed ? 6 : 8),
                          _SidebarItem(
                            label: 'Logout',
                            icon: Icons.logout_outlined,
                            selected: false,
                            danger: true,
                            onTap: () async => onLogout(),
                            collapsed: collapsed,
                            compact: collapsed && isShortSidebar,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.danger = false,
    this.collapsed = false,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool danger;
  final bool collapsed;
  final bool compact;

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final highlighted = widget.selected || _hovered;
    final accent = widget.danger ? _CashierUi.danger : _CashierUi.accentSoft;
    final iconBoxSize = widget.compact ? 28.0 : 30.0;
    final iconSize = widget.compact ? 15.0 : 16.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (value) => setState(() => _hovered = value),
        borderRadius: _CashierUi.radiusSm,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: widget.collapsed ? (widget.compact ? 8 : 10) : 12,
            vertical: widget.compact ? 9 : 12,
          ),
          decoration: BoxDecoration(
            gradient: widget.selected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x30D4A04A), Color(0x16130D07)],
                  )
                : null,
            color: widget.selected
                ? null
                : highlighted
                ? const Color(0xFF170F0A)
                : Colors.transparent,
            borderRadius: _CashierUi.radiusSm,
            border: Border.all(
              color: widget.selected
                  ? _CashierUi.borderStrong
                  : highlighted
                  ? const Color(0x24F5EDE0)
                  : const Color(0x16F5EDE0),
            ),
          ),
          child: Row(
            mainAxisAlignment: widget.collapsed
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                width: iconBoxSize,
                height: iconBoxSize,
                decoration: BoxDecoration(
                  color: highlighted
                      ? accent.withValues(alpha: widget.selected ? 0.2 : 0.12)
                      : const Color(0x14120A07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  widget.icon,
                  size: iconSize,
                  color: widget.selected
                      ? accent
                      : widget.danger
                      ? const Color(0xFFE7A9A9)
                      : const Color(0xCCF5EDE0),
                ),
              ),
              if (!widget.collapsed) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      color: widget.selected
                          ? _CashierUi.textPrimary
                          : widget.danger
                          ? const Color(0xFFF2D6D6)
                          : _CashierUi.textSecondary,
                      fontSize: 13.4,
                      fontWeight: widget.selected
                          ? FontWeight.w800
                          : FontWeight.w700,
                    ),
                  ),
                ),
              ],
              if (widget.selected && !widget.collapsed)
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: _CashierUi.accentSoft,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CashierLoadingPanel extends StatelessWidget {
  const _CashierLoadingPanel({
    this.title = 'Loading workspace',
    this.message = 'Preparing live cashier data.',
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0x1FD4A04A),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _CashierUi.accentSoft,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _CashierUi.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: const TextStyle(
                      color: _CashierUi.textMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: List.generate(
              3,
              (index) => Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: index == 2 ? 0 : 10),
                  child: Container(
                    height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xCC120A07),
                      borderRadius: _CashierUi.radiusMd,
                      border: Border.all(color: _CashierUi.border),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CashierDashboardPage extends StatefulWidget {
  const _CashierDashboardPage({required this.authController});

  final AuthController authController;

  @override
  State<_CashierDashboardPage> createState() => _CashierDashboardPageState();
}

class _CashierDashboardPageState extends State<_CashierDashboardPage> {
  late Future<CashierDashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<CashierDashboardData> _fetch() {
    return widget.authController.apiService.fetchCashierDashboard(
      widget.authController.token!,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CashierDashboardData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: _CashierLoadingPanel(
              title: 'Loading summary',
              message: 'Refreshing payment and handoff metrics.',
            ),
          );
        }

        if (snapshot.hasError) {
          return _ErrorPanel(
            message: snapshot.error.toString().replaceFirst('Exception: ', ''),
            onRetry: () => setState(() {
              _future = _fetch();
            }),
          );
        }

        final data = snapshot.data!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: _SectionTitle(
                    title: 'Live Summary',
                    subtitle:
                        'Compact cashier snapshot for the current service window.',
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    _future = _fetch();
                  }),
                  icon: const Icon(Icons.refresh, color: Color(0xFFF5EDE0)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MetricCard(
                  label: 'Awaiting Payment',
                  value: '${data.awaitingPaymentCount}',
                  icon: Icons.payments_outlined,
                  tone: const Color(0xFFE0AA52),
                  helper: 'Pending cashier confirmation',
                ),
                _MetricCard(
                  label: 'Paid / Barista',
                  value: '${data.paidPreparingCount}',
                  icon: Icons.local_cafe_outlined,
                  tone: const Color(0xFF6DB8FF),
                  helper: 'Paid orders now visible to barista',
                ),
                _MetricCard(
                  label: 'Ready for Handoff',
                  value: '${data.readyCount}',
                  icon: Icons.notifications_active_outlined,
                  tone: const Color(0xFF7BDBA2),
                  helper: 'Ready for pickup or rider handoff',
                ),
                _MetricCard(
                  label: 'Sales Today',
                  value: _peso(data.salesTodayTotal),
                  icon: Icons.trending_up_outlined,
                  tone: const Color(0xFFFFD28B),
                  helper: 'Gross cashier sales in this shift window',
                  wide: true,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
    this.helper,
    this.wide = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tone;
  final String? helper;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: wide ? 264 : 210,
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A120D), Color(0xFF120A07)],
        ),
        borderRadius: _CashierUi.radiusMd,
        border: Border.all(color: const Color(0x22F5EDE0)),
        boxShadow: _CashierUi.shadowSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: _CashierUi.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.25,
                  ),
                ),
              ),
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: tone.withValues(alpha: 0.18)),
                ),
                child: Icon(icon, color: tone, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              color: _CashierUi.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          if (helper != null) ...[
            const SizedBox(height: 6),
            Text(
              helper!,
              style: const TextStyle(
                color: _CashierUi.textSecondary,
                fontSize: 11.8,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: _CashierUi.radiusLg,
      child: Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A120D), Color(0xFF130B08)],
          ),
          borderRadius: _CashierUi.radiusLg,
          border: Border.all(color: const Color(0x1FF5EDE0)),
          boxShadow: _CashierUi.shadowSoft,
        ),
        child: child,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
    this.eyebrow,
  });

  final String title;
  final String subtitle;
  final String? eyebrow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          Text(
            eyebrow!,
            style: const TextStyle(
              color: _CashierUi.accentSoft,
              fontSize: 11.2,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 5),
        ],
        Text(
          title,
          style: const TextStyle(
            color: _CashierUi.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: _CashierUi.textSecondary,
            fontSize: 13.2,
            height: 1.42,
          ),
        ),
      ],
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Something went wrong',
            style: TextStyle(
              color: Color(0xFFF5EDE0),
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(color: Color(0xB3F5EDE0), height: 1.5),
          ),
          const SizedBox(height: 18),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                color: _CashierUi.textMuted,
                fontWeight: FontWeight.w800,
                fontSize: 12.2,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: _CashierUi.textPrimary,
                height: 1.35,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: emphasized
                  ? _CashierUi.textPrimary
                  : _CashierUi.textSecondary,
              fontWeight: emphasized ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: emphasized ? _CashierUi.accentSoft : _CashierUi.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: emphasized ? 15 : 13.8,
          ),
        ),
      ],
    );
  }
}

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      decoration: BoxDecoration(
        color: const Color(0x70120A07),
        borderRadius: _CashierUi.radiusMd,
        border: Border.all(color: _CashierUi.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _CashierUi.accentSoft,
              fontSize: 12.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.hint,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0x70120A07),
        borderRadius: _CashierUi.radiusMd,
        border: Border.all(color: _CashierUi.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hint,
                prefixIcon: const Icon(Icons.search, size: 18),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              onSubmitted: (_) => onSubmit(),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(onPressed: onSubmit, child: const Text('Search')),
        ],
      ),
    );
  }
}

String _peso(double amount) => 'PHP ${amount.toStringAsFixed(2)}';

String _title(String value) {
  if (value.isEmpty) return '-';
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _timeLabel(DateTime? value) {
  if (value == null) return '-';
  final local = value.toLocal();
  final hour = local.hour == 0
      ? 12
      : local.hour > 12
      ? local.hour - 12
      : local.hour;
  final minute = local.minute.toString().padLeft(2, '0');
  final meridiem = local.hour >= 12 ? 'PM' : 'AM';
  return '${local.month}/${local.day}/${local.year} $hour:$minute $meridiem';
}

class _CashierOrdersPage extends StatefulWidget {
  const _CashierOrdersPage({required this.authController});

  final AuthController authController;

  @override
  State<_CashierOrdersPage> createState() => _CashierOrdersPageState();
}

class _CashierOrdersPageState extends State<_CashierOrdersPage> {
  static const _statusGroups = <String, String>{
    'awaiting_payment': 'Awaiting Payment',
    'paid_preparing': 'Paid / Barista',
    'ready': 'Ready for Handoff',
    'ready_for_rider': 'Ready for Rider',
    'completed': 'Completed',
  };

  late Future<Map<String, List<AdminOrder>>> _future;
  AdminOrder? _selectedOrder;
  String _activeStatusGroup = 'awaiting_payment';

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  @override
  void dispose() {
    _releaseCashierLock(_selectedOrder);
    super.dispose();
  }

  Future<Map<String, List<AdminOrder>>> _fetch() async {
    final entries = await Future.wait(
      _statusGroups.keys.map((statusGroup) async {
        final orders = await widget.authController.apiService
            .fetchCashierOrders(
              token: widget.authController.token!,
              statusGroup: statusGroup,
            );
        return MapEntry(statusGroup, orders);
      }),
    );

    final groupedOrders = <String, List<AdminOrder>>{
      for (final entry in entries) entry.key: entry.value,
    };
    final activeOrders =
        groupedOrders[_activeStatusGroup] ?? const <AdminOrder>[];
    final selectedId = _selectedOrder?.id;
    _selectedOrder = activeOrders.isEmpty
        ? null
        : selectedId == null
        ? activeOrders.first
        : _findOrder(activeOrders, selectedId) ?? activeOrders.first;
    return groupedOrders;
  }

  Future<void> _refresh() async {
    final future = _fetch();
    setState(() {
      _future = future;
    });
    await future;
  }

  bool _requiresCashierLock(AdminOrder? order) =>
      order != null &&
      (order.status == 'pending_payment' ||
          order.status == 'ready_for_handoff' ||
          order.status == 'ready');

  bool _canVerifyPayment(AdminOrder? order) =>
      order != null &&
      order.status == 'pending_payment' &&
      !order.isLockedByAnotherUser &&
      (order.availableActions.contains('verify_payment') ||
          order.availableActions.contains('mark_paid'));

  bool _canCompleteOrder(AdminOrder? order) =>
      order != null &&
      (order.status == 'ready_for_handoff' || order.status == 'ready') &&
      !order.isLockedByAnotherUser &&
      order.availableActions.contains('mark_completed');

  bool _canConfirmRiderHandoff(AdminOrder? order) =>
      order != null &&
      _isDeliveryReadyForRiderConfirmation(order) &&
      !order.isLockedByAnotherUser &&
      order.availableActions.contains('mark_rider_ready');

  Future<void> _releaseCashierLock(AdminOrder? order) async {
    if (!_requiresCashierLock(order) || order == null) return;
    if (!order.isLockedByCurrentUser) return;

    try {
      await widget.authController.apiService.unlockCashierOrder(
        token: widget.authController.token!,
        orderId: order.id,
      );
    } catch (_) {}
  }

  Future<void> _claimCashierLock(
    AdminOrder? order, {
    bool showErrors = true,
  }) async {
    if (!_requiresCashierLock(order) || order == null) return;
    if (order.isLockedByCurrentUser) return;

    try {
      final locked = await widget.authController.apiService.lockCashierOrder(
        token: widget.authController.token!,
        orderId: order.id,
      );

      if (!mounted || _selectedOrder?.id != locked.id) return;

      setState(() => _selectedOrder = locked);
    } catch (error) {
      if (showErrors && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_message(error))));
      }
      if (mounted) {
        await _refresh();
      }
    }
  }

  Future<void> _selectOrder(AdminOrder order) async {
    final previous = _selectedOrder;

    if (previous?.id == order.id) {
      await _claimCashierLock(order, showErrors: false);
      return;
    }

    setState(() => _selectedOrder = order);

    if (previous != null) {
      _releaseCashierLock(previous);
    }

    await _claimCashierLock(order);
  }

  Future<void> _changeStatusGroup(
    String statusGroup,
    Map<String, List<AdminOrder>> groupedOrders,
  ) async {
    final previous = _selectedOrder;
    final activeOrders = groupedOrders[statusGroup] ?? const <AdminOrder>[];
    final nextOrder = activeOrders.isNotEmpty ? activeOrders.first : null;

    setState(() {
      _activeStatusGroup = statusGroup;
      _selectedOrder = nextOrder;
    });

    if (previous != null && previous.id != nextOrder?.id) {
      _releaseCashierLock(previous);
    }

    await _claimCashierLock(nextOrder, showErrors: false);
  }

  Future<void> _verifyPayment(AdminOrder order) async {
    final result = await showDialog<_PaymentFormResult>(
      context: context,
      builder: (context) => _PaymentDialog(order: order),
    );
    if (result == null) return;

    try {
      final updated = await widget.authController.apiService
          .verifyCashierOrderPayment(
            token: widget.authController.token!,
            orderId: order.id,
            method: result.method,
            cashReceived: result.cashReceived,
            reference: result.reference,
            walletProvider: result.walletProvider,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Payment verified.')));
      setState(() => _selectedOrder = updated);
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_message(error))));
      await _refresh();
    }
  }

  Future<void> _printOrder(AdminOrder order) async {
    try {
      await printReceipt(order);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_message(error))));
      await _refresh();
    }
  }

  Future<void> _updateOrderStatus(AdminOrder order, String status) async {
    try {
      final updated = await widget.authController.apiService
          .updateCashierOrderStatus(
            token: widget.authController.token!,
            orderId: order.id,
            status: status,
          );

      if (!mounted) return;

      final nextStatusGroup = _cashierStatusGroupForOrder(updated);
      final message = switch (status) {
        'completed' => 'Order marked as picked up.',
        'ready_for_rider' => 'Order released to rider queue.',
        _ => 'Order status updated.',
      };

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      setState(() {
        _activeStatusGroup = nextStatusGroup;
        _selectedOrder = updated;
      });
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_message(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, List<AdminOrder>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: _CashierLoadingPanel(
              title: 'Loading orders',
              message: 'Syncing the live cashier queue.',
            ),
          );
        }

        if (snapshot.hasError) {
          return _ErrorPanel(
            message: _message(snapshot.error!),
            onRetry: _refresh,
          );
        }

        final groupedOrders = {
          for (final entry in _statusGroups.entries)
            entry.key: snapshot.data?[entry.key] ?? const <AdminOrder>[],
        };

        return SizedBox.expand(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 1060;
              final compact = constraints.maxWidth < 1320;
              final list = _OrdersListPane(
                statusGroups: _statusGroups,
                groupedOrders: groupedOrders,
                activeStatusGroup: _activeStatusGroup,
                selectedOrderId: _selectedOrder?.id,
                onStatusGroupChanged: (statusGroup) {
                  _changeStatusGroup(statusGroup, groupedOrders);
                },
                onSelect: (order) {
                  _selectOrder(order);
                },
                onRefresh: _refresh,
              );
              final details = _OrderDetailsPane(
                order: _selectedOrder,
                onRefresh: _refresh,
              );
              final actions = _OrderActionsPane(
                activeStatusGroup: _activeStatusGroup,
                order: _selectedOrder,
                onVerifyPayment: _canVerifyPayment(_selectedOrder)
                    ? () => _verifyPayment(_selectedOrder!)
                    : null,
                onAdvanceStatus:
                    (_canCompleteOrder(_selectedOrder) ||
                        _canConfirmRiderHandoff(_selectedOrder))
                    ? (status) => _updateOrderStatus(_selectedOrder!, status)
                    : null,
                onPrintReceipt:
                    (_selectedOrder?.paymentStatus == 'paid' ||
                        _selectedOrder?.status == 'completed')
                    ? () => _printOrder(_selectedOrder!)
                    : null,
              );

              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 5, child: list),
                    const SizedBox(height: 12),
                    Expanded(flex: 6, child: details),
                    const SizedBox(height: 12),
                    SizedBox(height: 178, child: actions),
                  ],
                );
              }

              if (compact) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 5, child: list),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 6,
                      child: Column(
                        children: [
                          Expanded(child: details),
                          const SizedBox(height: 12),
                          SizedBox(height: 188, child: actions),
                        ],
                      ),
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 4, child: list),
                  const SizedBox(width: 12),
                  Expanded(flex: 5, child: details),
                  const SizedBox(width: 12),
                  Expanded(flex: 3, child: actions),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _OrdersListPane extends StatelessWidget {
  const _OrdersListPane({
    required this.statusGroups,
    required this.groupedOrders,
    required this.activeStatusGroup,
    required this.selectedOrderId,
    required this.onStatusGroupChanged,
    required this.onSelect,
    required this.onRefresh,
  });

  final Map<String, String> statusGroups;
  final Map<String, List<AdminOrder>> groupedOrders;
  final String activeStatusGroup;
  final int? selectedOrderId;
  final ValueChanged<String> onStatusGroupChanged;
  final ValueChanged<AdminOrder> onSelect;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final totalOrders = groupedOrders.values.fold<int>(
      0,
      (sum, orders) => sum + orders.length,
    );

    final activeOrders =
        groupedOrders[activeStatusGroup] ?? const <AdminOrder>[];

    return _Panel(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: _SectionTitle(
                  eyebrow: 'LIVE QUEUE',
                  title: 'Order Queue',
                  subtitle: '',
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage payment, receipts, and live order tracking after New Order.',
            style: TextStyle(
              color: _CashierUi.textSecondary,
              fontSize: 12.4,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0x54120A07),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _CashierUi.border),
              ),
              child: Row(
                children: [
                  for (var index = 0; index < statusGroups.length; index++) ...[
                    if (index > 0) const SizedBox(width: 4),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final entry = statusGroups.entries.elementAt(index);
                          final selected = entry.key == activeStatusGroup;
                          final count = groupedOrders[entry.key]?.length ?? 0;

                          return InkWell(
                            onTap: () => onStatusGroupChanged(entry.key),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0x22D4A04A)
                                    : const Color(0x00120A07),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0x55D4A04A)
                                      : const Color(0x00F5EDE0),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      entry.value,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: selected
                                            ? const Color(0xFFF6D79A)
                                            : _CashierUi.textSecondary,
                                        fontSize: 10.8,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? const Color(0x2AF6D79A)
                                          : const Color(0x1FF5EDE0),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '$count',
                                      style: TextStyle(
                                        color: selected
                                            ? const Color(0xFFF6D79A)
                                            : _CashierUi.textMuted,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$totalOrders live orders in queue',
                  style: const TextStyle(
                    color: _CashierUi.textMuted,
                    fontSize: 11.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Text(
                'Select an order',
                style: TextStyle(
                  color: _CashierUi.textMuted,
                  fontSize: 11.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: activeOrders.isEmpty
                ? _QueueStatusEmpty(title: statusGroups[activeStatusGroup]!)
                : Scrollbar(
                    thumbVisibility: true,
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: 8),
                      itemCount: activeOrders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final order = activeOrders[index];
                        return _QueueOrderTile(
                          order: order,
                          selected: selectedOrderId == order.id,
                          onTap: () => onSelect(order),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _OrderListCard extends StatefulWidget {
  const _OrderListCard({
    required this.order,
    required this.selected,
    required this.onTap,
  });

  final AdminOrder order;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_OrderListCard> createState() => _OrderListCardState();
}

class _OrderListCardState extends State<_OrderListCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final urgency = _urgencyForOrder(order);
    final createdAt = order.createdAt ?? order.orderedAt;
    final highlighted = widget.selected || _hovered;

    return InkWell(
      onTap: widget.onTap,
      onHover: (value) => setState(() => _hovered = value),
      borderRadius: _CashierUi.radiusMd,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.fromLTRB(0, 0, 14, 0),
        decoration: BoxDecoration(
          gradient: highlighted
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0x40231610), Color(0xFF120A07)],
                )
              : null,
          color: highlighted ? null : const Color(0xFF120A07),
          borderRadius: _CashierUi.radiusMd,
          border: Border.all(
            color: widget.selected
                ? const Color(0x85D4A04A)
                : highlighted
                ? const Color(0x26F5EDE0)
                : const Color(0x16F5EDE0),
          ),
          boxShadow: highlighted ? _CashierUi.shadowSoft : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: urgency.color,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(18),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      order.orderNumber,
                                      style: const TextStyle(
                                        color: _CashierUi.textPrimary,
                                        fontSize: 14.8,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (order.queueNumber != null) ...[
                                    const SizedBox(width: 8),
                                    _StatusBadge(
                                      label: 'Q${order.queueNumber}',
                                      tone: _CashierUi.accentSoft,
                                      compact: true,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                order.displayCustomerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _CashierUi.textSecondary,
                                  fontSize: 12.9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (order.isLockedByAnotherUser) ...[
                                const SizedBox(height: 3),
                                Text(
                                  'Locked by ${order.lockOwnerName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFFFC86A),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: urgency.color.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: urgency.color.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _peso(order.total),
                                style: const TextStyle(
                                  color: _CashierUi.accentSoft,
                                  fontSize: 14.3,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                urgency.label,
                                style: TextStyle(
                                  color: urgency.color,
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _StatusBadge(
                          label: _sourceLabel(order),
                          tone: const Color(0xFF8AB4FF),
                        ),
                        _StatusBadge(
                          label: _fulfillmentLabel(order),
                          tone: const Color(0xFF4DD0B1),
                        ),
                        _StatusBadge(
                          label: _paymentStatusLabel(order),
                          tone: _paymentTone(order.paymentStatus),
                        ),
                        _StatusBadge(
                          label: _orderStatusLabel(order.status, order: order),
                          tone: _orderTone(order.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x54140C08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Created ${_relativeTimeLabel(createdAt)}',
                              style: const TextStyle(
                                color: _CashierUi.textSecondary,
                                fontSize: 11.6,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            _timeLabel(createdAt),
                            style: const TextStyle(
                              color: _CashierUi.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderDetailsPane extends StatelessWidget {
  const _OrderDetailsPane({required this.order, required this.onRefresh});

  final AdminOrder? order;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (order == null) {
      return const _Panel(
        padding: EdgeInsets.all(16),
        child: _CompactEmptyState(
          icon: Icons.point_of_sale_outlined,
          title: 'Select an order',
          message:
              'Choose a queue item to see payment and fulfillment actions.',
        ),
      );
    }

    final selectedOrder = order!;
    final createdAt = selectedOrder.createdAt ?? selectedOrder.orderedAt;

    return _Panel(
      padding: const EdgeInsets.all(14),
      child: Scrollbar(
        thumbVisibility: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1C120D), Color(0xFF130B08)],
                  ),
                  borderRadius: _CashierUi.radiusMd,
                  border: Border.all(color: const Color(0x24F5EDE0)),
                  boxShadow: _CashierUi.shadowSoft,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SELECTED ORDER',
                                style: TextStyle(
                                  color: _CashierUi.textMuted,
                                  fontSize: 10.8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _shortOrderNumber(selectedOrder),
                                style: const TextStyle(
                                  color: _CashierUi.textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                selectedOrder.orderNumber,
                                style: const TextStyle(
                                  color: _CashierUi.textMuted,
                                  fontSize: 11.8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${selectedOrder.displayCustomerName} - ${_relativeTimeLabel(createdAt)}',
                                style: const TextStyle(
                                  color: _CashierUi.textSecondary,
                                  fontSize: 12.4,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: onRefresh,
                          icon: const Icon(
                            Icons.refresh,
                            color: _CashierUi.textPrimary,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _StatusBadge(
                          label: _paymentStatusLabel(selectedOrder),
                          tone: _paymentTone(selectedOrder.paymentStatus),
                        ),
                        _StatusBadge(
                          label: _sourceLabel(selectedOrder),
                          tone: const Color(0xFF8AB4FF),
                        ),
                        _StatusBadge(
                          label: _fulfillmentLabel(selectedOrder),
                          tone: const Color(0xFF4DD0B1),
                        ),
                      ],
                    ),
                    if (selectedOrder.isLocked) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selectedOrder.isLockedByCurrentUser
                              ? const Color(0x1F4DD0B1)
                              : const Color(0x1FFFC86A),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selectedOrder.isLockedByCurrentUser
                                ? const Color(0x334DD0B1)
                                : const Color(0x33FFC86A),
                          ),
                        ),
                        child: Text(
                          selectedOrder.isLockedByCurrentUser
                              ? 'You are currently processing this order.'
                              : 'Locked by ${selectedOrder.lockOwnerName}. Actions are disabled until the lock is released.',
                          style: const TextStyle(
                            color: _CashierUi.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x54140C08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0x18F5EDE0)),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 8,
                        spacing: 12,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 180,
                              maxWidth: 560,
                            ),
                            child: Text(
                              _orderItemSummary(selectedOrder),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _CashierUi.textSecondary,
                                fontSize: 12.1,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                          ),
                          Text(
                            _peso(selectedOrder.total),
                            style: const TextStyle(
                              color: _CashierUi.accentSoft,
                              fontSize: 13.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _DetailsSection(
                title: 'Customer / Fulfillment',
                child: Column(
                  children: [
                    _InfoRow(
                      label: 'Customer',
                      value: selectedOrder.displayCustomerName,
                    ),
                    _InfoRow(
                      label: 'Order Type',
                      value: _title(selectedOrder.orderType ?? '-'),
                    ),
                    _InfoRow(
                      label: 'Fulfillment',
                      value: _fulfillmentValue(selectedOrder),
                    ),
                    _InfoRow(
                      label: 'Source',
                      value: _sourceValue(selectedOrder),
                    ),
                    _InfoRow(label: 'Created', value: _timeLabel(createdAt)),
                    if ((selectedOrder.guestPhone ?? '').isNotEmpty)
                      _InfoRow(
                        label: 'Phone',
                        value: selectedOrder.guestPhone ?? '-',
                      ),
                    if ((selectedOrder.deliveryAddress ?? '').isNotEmpty)
                      _InfoRow(
                        label: 'Address',
                        value: selectedOrder.deliveryAddress ?? '-',
                      ),
                    if ((selectedOrder.notes ?? '').isNotEmpty)
                      _InfoRow(label: 'Notes', value: selectedOrder.notes!),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _DetailsSection(
                title: 'Items',
                child: Column(
                  children: [
                    for (final item in selectedOrder.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF120A07),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0x12F5EDE0)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.itemName,
                                      style: const TextStyle(
                                        color: Color(0xFFF5EDE0),
                                        fontSize: 13.2,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if ((item.notes ?? '').isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        item.notes!,
                                        style: const TextStyle(
                                          color: Color(0x99F5EDE0),
                                          fontSize: 11.8,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${item.quantity} x ${_peso(item.unitPrice)}',
                                    style: const TextStyle(
                                      color: Color(0xBFF5EDE0),
                                      fontSize: 11.8,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _peso(item.lineTotal),
                                    style: const TextStyle(
                                      color: _CashierUi.accentSoft,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _DetailsSection(
                title: 'Payment',
                child: Column(
                  children: [
                    _InfoRow(
                      label: 'Payment Status',
                      value: _paymentStatusValue(selectedOrder),
                    ),
                    _InfoRow(
                      label: 'Payment Method',
                      value: _title(selectedOrder.paymentMethod ?? '-'),
                    ),
                    _InfoRow(
                      label: 'Reference',
                      value: selectedOrder.paymentReference ?? '-',
                    ),
                    _TotalRow(
                      label: 'Subtotal',
                      value: _peso(selectedOrder.subtotal),
                    ),
                    const SizedBox(height: 8),
                    _TotalRow(
                      label: 'Total',
                      value: _peso(selectedOrder.total),
                      emphasized: true,
                    ),
                  ],
                ),
              ),
              if ((selectedOrder.proofOfDelivery?.photoUrl ?? '').isNotEmpty ||
                  (selectedOrder.proofOfDelivery?.receiverName ?? '')
                      .isNotEmpty ||
                  (selectedOrder.proofOfDelivery?.note ?? '').isNotEmpty) ...[
                const SizedBox(height: 12),
                _DetailsSection(
                  title: 'Proof of Delivery',
                  child: Column(
                    children: [
                      if ((selectedOrder.proofOfDelivery?.receiverName ?? '')
                          .isNotEmpty)
                        _InfoRow(
                          label: 'Receiver',
                          value: selectedOrder.proofOfDelivery!.receiverName!,
                        ),
                      if ((selectedOrder.proofOfDelivery?.note ?? '')
                          .isNotEmpty)
                        _InfoRow(
                          label: 'Proof Note',
                          value: selectedOrder.proofOfDelivery!.note!,
                        ),
                      if ((selectedOrder.proofOfDelivery?.photoUrl ?? '')
                          .isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              selectedOrder.proofOfDelivery!.photoUrl!,
                              height: 220,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    height: 120,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF120A07),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: _CashierUi.border,
                                      ),
                                    ),
                                    child: const Text(
                                      'Proof photo unavailable',
                                      style: TextStyle(
                                        color: _CashierUi.textSecondary,
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderActionsPane extends StatelessWidget {
  const _OrderActionsPane({
    required this.activeStatusGroup,
    required this.order,
    required this.onVerifyPayment,
    required this.onAdvanceStatus,
    required this.onPrintReceipt,
  });

  final String activeStatusGroup;
  final AdminOrder? order;
  final Future<void> Function()? onVerifyPayment;
  final Future<void> Function(String status)? onAdvanceStatus;
  final Future<void> Function()? onPrintReceipt;

  @override
  Widget build(BuildContext context) {
    if (order == null) {
      return const _Panel(
        padding: EdgeInsets.all(14),
        child: _CompactEmptyState(
          icon: Icons.touch_app_outlined,
          title: 'Actions',
          message: 'Select an order to show cashier controls.',
        ),
      );
    }

    final selectedOrder = order!;
    final nextAction = _nextAction(selectedOrder);

    return _Panel(
      padding: const EdgeInsets.all(14),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: _SectionTitle(
                    eyebrow: 'CONTROL PANEL',
                    title: 'Next Action',
                    subtitle: 'Only relevant controls are shown.',
                  ),
                ),
                _StatusBadge(
                  label: _orderStatusLabel(
                    selectedOrder.status,
                    order: selectedOrder,
                  ),
                  tone: _orderTone(selectedOrder.status),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (nextAction != null)
              SizedBox(
                height: 58,
                child: _OrderActionButton.primary(
                  onPressed: nextAction.onPressed,
                  icon: nextAction.icon,
                  label: nextAction.label,
                ),
              )
            else
              Container(
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0x78120A07),
                  borderRadius: _CashierUi.radiusMd,
                  border: Border.all(color: _CashierUi.border),
                ),
                child: const Text(
                  'No workflow action needed',
                  style: TextStyle(
                    color: _CashierUi.textSecondary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            if (onPrintReceipt != null &&
                nextAction?.label != 'Reprint Receipt')
              SizedBox(
                height: 48,
                child: _OrderActionButton.secondary(
                  onPressed: onPrintReceipt,
                  icon: Icons.receipt_long_outlined,
                  label: 'Reprint Receipt',
                ),
              ),
            _ActionHint(order: selectedOrder),
          ],
        ),
      ),
    );
  }

  _CashierAction? _nextAction(AdminOrder selectedOrder) {
    if (selectedOrder.isLockedByAnotherUser) {
      return _CashierAction(
        label: 'Locked by ${selectedOrder.lockOwnerName}',
        icon: Icons.lock_outline,
        onPressed: null,
      );
    }

    switch (selectedOrder.status) {
      case 'pending_payment':
        if (onVerifyPayment == null) return null;
        return _CashierAction(
          label: 'Pay ${_peso(selectedOrder.total)}',
          icon: Icons.payments_outlined,
          onPressed: onVerifyPayment!,
        );
      case 'paid':
      case 'preparing':
        return const _CashierAction(
          label: 'Waiting for barista',
          icon: Icons.local_cafe_outlined,
          onPressed: null,
        );
      case 'ready_for_handoff':
      case 'ready':
        if (onAdvanceStatus == null) return null;
        if (_isDeliveryReadyForRiderConfirmation(selectedOrder)) {
          return _CashierAction(
            label: 'Confirm for Rider Pickup',
            icon: Icons.two_wheeler_outlined,
            onPressed: () => onAdvanceStatus!('ready_for_rider'),
          );
        }
        return _CashierAction(
          label: 'Mark as Picked Up',
          icon: Icons.hail_outlined,
          onPressed: () => onAdvanceStatus!('completed'),
        );
      case 'ready_for_rider':
        return const _CashierAction(
          label: 'Released to rider queue',
          icon: Icons.two_wheeler_outlined,
          onPressed: null,
        );
      case 'completed':
        if (onPrintReceipt == null) return null;
        return _CashierAction(
          label: 'Reprint Receipt',
          icon: Icons.receipt_long_outlined,
          onPressed: onPrintReceipt!,
        );
      default:
        return null;
    }
  }
}

class _CashierAction {
  const _CashierAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Future<void> Function()? onPressed;
}

class _ActionHint extends StatelessWidget {
  const _ActionHint({required this.order});

  final AdminOrder order;

  @override
  Widget build(BuildContext context) {
    final hint = order.isLockedByAnotherUser
        ? 'This order is currently locked by ${order.lockOwnerName}. Refresh or wait until it is released before taking action.'
        : switch (order.status) {
            'pending_payment' =>
              'Collect payment to move this order into the live queue.',
            'paid' =>
              'Payment is confirmed. The barista can now see this order.',
            'preparing' =>
              'The barista has accepted the order and is preparing it.',
            'ready_for_handoff' || 'ready' =>
              _isDeliveryReadyForRiderConfirmation(order)
                  ? 'The order is fully prepared and paid. Confirm rider pickup to release it to the rider queue.'
                  : 'The order is ready for customer pickup or serving. Hand it off to close the cashier flow.',
            'ready_for_rider' =>
              'The order is ready from barista. Confirm rider pickup here to release it to the rider account.',
            'rider_ready' =>
              'This delivery has been released to the rider queue and is waiting to be accepted.',
            'out_for_delivery' => 'The rider is delivering this order now.',
            'completed' =>
              'Order has been handed off and closed. Receipt remains available.',
            _ => 'Review the order status before taking action.',
          };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x78120A07),
        borderRadius: _CashierUi.radiusSm,
        border: Border.all(color: _CashierUi.border),
      ),
      child: Text(
        hint,
        style: const TextStyle(
          color: _CashierUi.textMuted,
          fontSize: 12,
          height: 1.35,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _QueueStatusEmpty extends StatelessWidget {
  const _QueueStatusEmpty({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0x1FD4A04A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x30D4A04A)),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.receipt_long_outlined,
                color: _CashierUi.accentSoft,
                size: 19,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'No $title orders',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _CashierUi.textPrimary,
                fontSize: 12.8,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'This queue is currently clear.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _CashierUi.textSecondary,
                fontSize: 11.6,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueOrderTile extends StatefulWidget {
  const _QueueOrderTile({
    required this.order,
    required this.selected,
    required this.onTap,
  });

  final AdminOrder order;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_QueueOrderTile> createState() => _QueueOrderTileState();
}

class _QueueOrderTileState extends State<_QueueOrderTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final highlighted = widget.selected || _hovered;
    final createdAt = order.createdAt ?? order.orderedAt;

    return InkWell(
      onTap: widget.onTap,
      onHover: (value) => setState(() => _hovered = value),
      borderRadius: _CashierUi.radiusSm,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: highlighted
              ? const Color(0xFF18100B)
              : const Color(0xFF120A07),
          borderRadius: _CashierUi.radiusSm,
          border: Border.all(
            color: widget.selected
                ? const Color(0x55D4A04A)
                : highlighted
                ? const Color(0x28F5EDE0)
                : const Color(0x14F5EDE0),
          ),
          boxShadow: widget.selected
              ? const [
                  BoxShadow(
                    color: Color(0x16000000),
                    blurRadius: 14,
                    offset: Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final rightColumnWidth = constraints.maxWidth >= 360
                ? 148.0
                : 128.0;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _QueueCardText(
                        label: 'Order #',
                        value: _shortOrderNumber(order),
                        valueStyle: const TextStyle(
                          color: _CashierUi.textPrimary,
                          fontSize: 14.4,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _QueueCardText(
                        label: 'Customer',
                        value: order.displayCustomerName,
                        valueStyle: const TextStyle(
                          color: _CashierUi.textPrimary,
                          fontSize: 12.4,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _QueueCardText(
                        label: 'Main item',
                        value: _mainItemLabel(order),
                        valueStyle: const TextStyle(
                          color: _CashierUi.textSecondary,
                          fontSize: 12.2,
                          fontWeight: FontWeight.w700,
                          height: 1.32,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _QueueCardText(
                        label: 'Fulfillment',
                        value: _fulfillmentValue(order),
                        valueColor: _CashierUi.textMuted,
                      ),
                      const SizedBox(height: 10),
                      _QueueCardText(
                        label: 'Time',
                        value: _timeLabel(createdAt),
                        valueColor: _CashierUi.textMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: rightColumnWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _QueueCardText(
                        label: 'Total',
                        value: _peso(order.total),
                        alignEnd: true,
                        valueStyle: const TextStyle(
                          color: _CashierUi.accentSoft,
                          fontSize: 13.4,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _QueueCardText(
                        label: 'Payment status',
                        value: _paymentStatusValue(order),
                        alignEnd: true,
                        valueColor: _CashierUi.textSecondary,
                      ),
                      const SizedBox(height: 10),
                      _QueueCardText(
                        label: 'Source',
                        value: _sourceValue(order),
                        alignEnd: true,
                        valueColor: _CashierUi.textMuted,
                      ),
                      const SizedBox(height: 10),
                      _QueueCardText(
                        label: 'Order status',
                        value: _orderStatusLabel(order.status, order: order),
                        alignEnd: true,
                        valueColor: _CashierUi.textSecondary,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CompactEmptyState extends StatelessWidget {
  const _CompactEmptyState({
    this.icon,
    required this.title,
    required this.message,
  });

  final IconData? icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF16100B), Color(0xFF120A07)],
        ),
        borderRadius: _CashierUi.radiusMd,
        border: Border.all(color: const Color(0x18F5EDE0)),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0x1FD4A04A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x30D4A04A)),
              ),
              child: Icon(icon, color: const Color(0xFFF6D79A), size: 19),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _CashierUi.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(
                    color: _CashierUi.textSecondary,
                    fontSize: 12.2,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.tone,
    this.compact = false,
  });

  final String label;
  final Color tone;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 8,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tone.withValues(alpha: 0.26)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: tone,
          fontSize: compact ? 10.8 : 11.2,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _QueueCardText extends StatelessWidget {
  const _QueueCardText({
    required this.label,
    required this.value,
    this.alignEnd = false,
    this.valueColor,
    this.valueStyle,
  });

  final String label;
  final String value;
  final bool alignEnd;
  final Color? valueColor;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _CashierUi.textMuted,
            fontSize: 10.6,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          softWrap: true,
          textAlign: alignEnd ? TextAlign.right : TextAlign.left,
          style:
              valueStyle ??
              TextStyle(
                color:
                    valueColor ??
                    (alignEnd
                        ? _CashierUi.textPrimary
                        : _CashierUi.textSecondary),
                fontSize: 11.8,
                fontWeight: FontWeight.w700,
                height: 1.32,
              ),
        ),
      ],
    );
  }
}

class _OrderActionButton extends StatelessWidget {
  const _OrderActionButton.primary({
    required this.onPressed,
    required this.icon,
    required this.label,
  }) : _filled = true;

  const _OrderActionButton.secondary({
    required this.onPressed,
    required this.icon,
    required this.label,
  }) : _filled = false;

  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final bool _filled;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 15), const SizedBox(width: 7), Text(label)],
    );

    if (_filled) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _CashierUi.accent,
          foregroundColor: const Color(0xFF201308),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: child,
      );
    }

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: _CashierUi.textPrimary,
        side: const BorderSide(color: Color(0x2FD4A04A)),
        backgroundColor: const Color(0x33120A07),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: child,
    );
  }
}

class _OrderUrgency {
  const _OrderUrgency({required this.label, required this.color});

  final String label;
  final Color color;
}

_OrderUrgency _urgencyForOrder(AdminOrder order) {
  final createdAt = order.createdAt ?? order.orderedAt;
  if (createdAt == null) {
    return const _OrderUrgency(label: 'No time', color: Color(0x99F5EDE0));
  }

  final age = DateTime.now().difference(createdAt.toLocal());
  if (age.inMinutes >= 25) {
    return const _OrderUrgency(label: 'Very late', color: Color(0xFFFF7A7A));
  }
  if (age.inMinutes >= 12) {
    return const _OrderUrgency(
      label: 'Needs attention',
      color: Color(0xFFF6D79A),
    );
  }
  return const _OrderUrgency(label: 'On time', color: Color(0xFF7ED6A7));
}

String _relativeTimeLabel(DateTime? value) {
  if (value == null) return '-';
  final age = DateTime.now().difference(value.toLocal());
  if (age.inMinutes < 1) return 'just now';
  if (age.inMinutes < 60) return '${age.inMinutes}m ago';
  if (age.inHours < 24) {
    final minutes = age.inMinutes.remainder(60);
    return minutes == 0
        ? '${age.inHours}h ago'
        : '${age.inHours}h ${minutes}m ago';
  }
  return '${age.inDays}d ago';
}

String _shortOrderNumber(AdminOrder order) {
  final orderNumber = order.orderNumber.trim();
  if (orderNumber.isEmpty) {
    return 'Order #${order.id}';
  }

  final digits = RegExp(r'(\d{3,})$').firstMatch(orderNumber)?.group(1);
  if (digits != null) {
    return '#$digits';
  }

  final parts = orderNumber
      .split(RegExp(r'[-_\s]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  final shortValue = parts.isNotEmpty ? parts.last : orderNumber;
  return shortValue.length > 10
      ? shortValue.substring(shortValue.length - 10)
      : shortValue;
}

String _sourceValue(AdminOrder order) {
  final source = (order.source ?? '').toLowerCase();
  switch (source) {
    case 'mobile':
    case 'mobile_app':
    case 'app':
    case 'customer_app':
      return 'Mobile App';
    default:
      return 'POS';
  }
}

String _sourceLabel(AdminOrder order) => 'Source: ${_sourceValue(order)}';

String _fulfillmentValue(AdminOrder order) {
  final value = (order.fulfillmentType ?? order.orderType ?? 'dine_in')
      .toLowerCase();
  switch (value) {
    case 'pickup':
      return 'Pickup';
    case 'delivery':
      return 'Delivery';
    default:
      return 'Dine In';
  }
}

String _fulfillmentLabel(AdminOrder order) =>
    'Fulfillment: ${_fulfillmentValue(order)}';

String _paymentStatusValue(AdminOrder order) {
  final value = (order.paymentStatus ?? 'pending').toLowerCase();
  return value == 'paid' ? 'Paid' : 'Pending';
}

String _paymentStatusLabel(AdminOrder order) =>
    'Payment: ${_paymentStatusValue(order)}';

bool _isDeliveryOrder(AdminOrder order) =>
    (order.fulfillmentType ?? order.orderType ?? 'dine_in').toLowerCase() ==
    'delivery';

bool _isDeliveryReadyForRiderConfirmation(AdminOrder order) {
  final paymentStatus = (order.paymentStatus ?? '').toLowerCase();
  final preparationStatus = (order.preparationStatus ?? '').toLowerCase();

  return _isDeliveryOrder(order) &&
      paymentStatus == 'paid' &&
      (order.status == 'ready_for_handoff' ||
          order.status == 'ready' ||
          preparationStatus == 'ready');
}

String _orderStatusLabel(String value, {AdminOrder? order}) {
  switch (value) {
    case 'pending_payment':
      return 'Pending Payment';
    case 'ready_for_handoff':
    case 'ready':
      if (order != null && _isDeliveryReadyForRiderConfirmation(order)) {
        return 'Ready for Rider';
      }
      return 'Ready for Handoff';
    case 'ready_for_rider':
      return 'Ready for Rider';
    case 'rider_ready':
      return 'Rider Ready';
    case 'out_for_delivery':
      return 'Out for Delivery';
    default:
      return _title(value);
  }
}

String _mainItemLabel(AdminOrder order) {
  if (order.items.isEmpty) return 'No item details';
  final item = order.items.first;
  final extraCount = order.items.length - 1;
  return extraCount > 0 ? '${item.itemName} +$extraCount more' : item.itemName;
}

String _orderItemSummary(AdminOrder order) {
  if (order.items.isEmpty) return 'No item details';
  final itemNames = order.items.map((item) => item.itemName).toList();
  if (itemNames.length == 1) return itemNames.first;
  if (itemNames.length == 2) return '${itemNames[0]}, ${itemNames[1]}';
  return '${itemNames[0]}, ${itemNames[1]} +${itemNames.length - 2} more';
}

String _cashierStatusGroupForOrder(AdminOrder? order) {
  if (order == null) return 'awaiting_payment';
  switch (order.status) {
    case 'pending_payment':
      return 'awaiting_payment';
    case 'paid':
    case 'preparing':
      return 'paid_preparing';
    case 'ready_for_rider':
      return 'ready_for_rider';
    case 'rider_ready':
    case 'out_for_delivery':
      return 'completed';
    case 'ready_for_handoff':
    case 'ready':
      return 'ready';
    default:
      return 'completed';
  }
}

double _shiftPaymentTotal(CashierShiftData data, String method) {
  for (final entry in data.paymentBreakdown) {
    if (entry.method == method) {
      return entry.totalAmount;
    }
  }
  return 0;
}

Color _paymentTone(String? value) {
  switch (value) {
    case 'paid':
      return const Color(0xFF7ED6A7);
    case 'pending':
    case 'unpaid':
      return const Color(0xFFFFC86A);
    default:
      return const Color(0xFF8AB4FF);
  }
}

Color _orderTone(String value) {
  switch (value) {
    case 'pending_payment':
      return const Color(0xFFFFC86A);
    case 'paid':
    case 'preparing':
      return const Color(0xFF8AB4FF);
    case 'ready_for_handoff':
    case 'ready':
      return const Color(0xFF7ED6A7);
    case 'ready_for_rider':
      return const Color(0xFF6ED0FF);
    case 'rider_ready':
    case 'out_for_delivery':
      return const Color(0xFF72B6FF);
    case 'completed':
      return const Color(0xFFC9A6FF);
    default:
      return const Color(0xCCF5EDE0);
  }
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({required this.order});

  final AdminOrder order;

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  String _method = 'cash';
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _walletProviderController =
      TextEditingController();
  final TextEditingController _cashReceivedController = TextEditingController();

  @override
  void dispose() {
    _referenceController.dispose();
    _walletProviderController.dispose();
    _cashReceivedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF17100B),
      title: const Text(
        'Verify Payment',
        style: TextStyle(color: Color(0xFFF5EDE0)),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _method,
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'e_wallet', child: Text('E-Wallet')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _method = value);
              },
              decoration: const InputDecoration(labelText: 'Method'),
            ),
            if (_method == 'cash') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _cashReceivedController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Cash Received'),
              ),
            ],
            if (_method == 'e_wallet') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _walletProviderController,
                decoration: const InputDecoration(labelText: 'Wallet Provider'),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _referenceController,
              decoration: const InputDecoration(labelText: 'Reference'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              _PaymentFormResult(
                method: _method,
                reference: _referenceController.text.trim(),
                walletProvider: _walletProviderController.text.trim(),
                cashReceived: double.tryParse(
                  _cashReceivedController.text.trim(),
                ),
              ),
            );
          },
          child: const Text('Confirm Payment'),
        ),
      ],
    );
  }
}

class _PaymentFormResult {
  const _PaymentFormResult({
    required this.method,
    this.reference,
    this.walletProvider,
    this.cashReceived,
  });

  final String method;
  final String? reference;
  final String? walletProvider;
  final double? cashReceived;
}

class _CashierPaymentsPage extends StatefulWidget {
  const _CashierPaymentsPage({required this.authController});

  final AuthController authController;

  @override
  State<_CashierPaymentsPage> createState() => _CashierPaymentsPageState();
}

class _CashierPaymentsPageState extends State<_CashierPaymentsPage> {
  late Future<List<AdminOrder>> _future;
  final TextEditingController _searchController = TextEditingController();
  AdminOrder? _selectedOrder;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<AdminOrder>> _fetch() async {
    final orders = await widget.authController.apiService.fetchCashierPayments(
      token: widget.authController.token!,
      search: _searchController.text.trim(),
    );
    _selectedOrder = orders.isNotEmpty ? orders.first : null;
    return orders;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AdminOrder>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const _CashierLoadingPanel(
            title: 'Loading payments',
            message: 'Gathering unpaid and pending-payment orders.',
          );
        }

        if (snapshot.hasError) {
          return _ErrorPanel(
            message: _message(snapshot.error!),
            onRetry: () => setState(() {
              _future = _fetch();
            }),
          );
        }

        final orders = snapshot.data ?? const <AdminOrder>[];

        return Column(
          children: [
            _SearchBar(
              controller: _searchController,
              hint: 'Search unpaid or pending-payment orders',
              onSubmit: () => setState(() {
                _future = _fetch();
              }),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 1120;
                final list = _Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle(
                        title: 'Payments',
                        subtitle: 'Unpaid and pending-payment orders only.',
                      ),
                      const SizedBox(height: 14),
                      if (orders.isEmpty)
                        const _CompactEmptyState(
                          icon: Icons.payments_outlined,
                          title: 'No payment exceptions',
                          message:
                              'No unpaid or pending-payment orders match the current search.',
                        )
                      else
                        ...orders.map(
                          (order) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _OrderListCard(
                              order: order,
                              selected: _selectedOrder?.id == order.id,
                              onTap: () =>
                                  setState(() => _selectedOrder = order),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
                final details = _OrderDetailsPane(
                  order: _selectedOrder,
                  onRefresh: () async {
                    setState(() {
                      _future = _fetch();
                    });
                  },
                );
                final actions = _OrderActionsPane(
                  activeStatusGroup: _cashierStatusGroupForOrder(
                    _selectedOrder,
                  ),
                  order: _selectedOrder,
                  onVerifyPayment: _selectedOrder?.status == 'pending_payment'
                      ? () async {
                          final result = await showDialog<_PaymentFormResult>(
                            context: context,
                            builder: (context) =>
                                _PaymentDialog(order: _selectedOrder!),
                          );
                          if (result == null) return;
                          final updated = await widget.authController.apiService
                              .verifyCashierOrderPayment(
                                token: widget.authController.token!,
                                orderId: _selectedOrder!.id,
                                method: result.method,
                                cashReceived: result.cashReceived,
                                reference: result.reference,
                                walletProvider: result.walletProvider,
                              );
                          setState(() {
                            _selectedOrder = updated;
                            _future = _fetch();
                          });
                        }
                      : null,
                  onAdvanceStatus: null,
                  onPrintReceipt: _selectedOrder?.paymentStatus == 'paid'
                      ? () => printReceipt(_selectedOrder!)
                      : null,
                );

                if (stacked) {
                  return Column(
                    children: [
                      list,
                      const SizedBox(height: 14),
                      details,
                      const SizedBox(height: 14),
                      actions,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 470, child: list),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        children: [
                          details,
                          const SizedBox(height: 14),
                          actions,
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _CashierReceiptsPage extends StatefulWidget {
  const _CashierReceiptsPage({required this.authController});

  final AuthController authController;

  @override
  State<_CashierReceiptsPage> createState() => _CashierReceiptsPageState();
}

class _CashierReceiptsPageState extends State<_CashierReceiptsPage> {
  late Future<List<AdminOrder>> _future;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _receiptListController = ScrollController();
  AdminOrder? _selectedOrder;
  _ReceiptQuickFilter? _quickFilter = _ReceiptQuickFilter.all;

  _ReceiptQuickFilter get _activeQuickFilter =>
      _quickFilter ?? _ReceiptQuickFilter.all;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _receiptListController.dispose();
    super.dispose();
  }

  Future<List<AdminOrder>> _fetch() async {
    final fetched = await widget.authController.apiService.fetchCashierReceipts(
      token: widget.authController.token!,
      search: _searchController.text.trim(),
    );
    final orders = fetched
        .where(
          (order) =>
              _activeQuickFilter.matches(order.createdAt ?? order.orderedAt),
        )
        .toList(growable: false);
    final selectedId = _selectedOrder?.id;
    _selectedOrder = selectedId == null
        ? (orders.isNotEmpty ? orders.first : null)
        : _findOrder(orders, selectedId) ??
              (orders.isNotEmpty ? orders.first : null);
    return orders;
  }

  Future<void> _openReceiptPreview(AdminOrder order) async {
    setState(() => _selectedOrder = order);
    await showDialog<void>(
      context: context,
      builder: (context) => _ReceiptPreviewDialog(order: order),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AdminOrder>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const _CashierLoadingPanel(
            title: 'Loading receipts',
            message: 'Preparing completed transactions.',
          );
        }

        if (snapshot.hasError) {
          return _ErrorPanel(
            message: _message(snapshot.error!),
            onRetry: () => setState(() {
              _future = _fetch();
            }),
          );
        }

        final orders = snapshot.data ?? const <AdminOrder>[];
        final hasSearchQuery = _searchController.text.trim().isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SearchBar(
              controller: _searchController,
              hint: 'Search by order ID, customer name, or phone',
              onSubmit: () => setState(() {
                _future = _fetch();
              }),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final filter in _ReceiptQuickFilter.values) ...[
                  if (filter != _ReceiptQuickFilter.values.first)
                    const SizedBox(width: 8),
                  _ReceiptQuickFilterChip(
                    label: filter.label,
                    selected: _activeQuickFilter == filter,
                    onTap: () {
                      setState(() {
                        _quickFilter = filter;
                        _future = _fetch();
                      });
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _Panel(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionTitle(
                      title: 'Receipts',
                      subtitle:
                          'Look up completed transactions and reprint receipts.',
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Showing ${orders.length} result${orders.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: _CashierUi.textMuted,
                        fontSize: 11.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (orders.isEmpty)
                      _CompactEmptyState(
                        icon: Icons.print_outlined,
                        title: hasSearchQuery
                            ? 'No matching receipts'
                            : 'No completed transactions yet',
                        message: hasSearchQuery
                            ? 'Try a different order ID, customer name, or phone number.'
                            : 'Completed and paid transactions will appear here for quick lookup and reprinting.',
                      )
                    else
                      Expanded(
                        child: Scrollbar(
                          controller: _receiptListController,
                          thumbVisibility: true,
                          child: ListView.separated(
                            controller: _receiptListController,
                            padding: EdgeInsets.zero,
                            itemCount: orders.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final order = orders[index];
                              return _ReceiptTransactionTile(
                                order: order,
                                selected: _selectedOrder?.id == order.id,
                                onTap: () => _openReceiptPreview(order),
                              );
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReceiptPreviewDialog extends StatefulWidget {
  const _ReceiptPreviewDialog({required this.order});

  final AdminOrder order;

  @override
  State<_ReceiptPreviewDialog> createState() => _ReceiptPreviewDialogState();
}

class _ReceiptPreviewDialogState extends State<_ReceiptPreviewDialog> {
  final ScrollController _previewScrollController = ScrollController();

  @override
  void dispose() {
    _previewScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;

    return Dialog(
      backgroundColor: const Color(0xFF17100B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 420,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionTitle(
                title: 'Receipt Preview',
                subtitle: 'Thermal-style printable receipt',
              ),
              const SizedBox(height: 12),
              Flexible(
                child: Scrollbar(
                  controller: _previewScrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _previewScrollController,
                    padding: const EdgeInsets.only(right: 8),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: _ReceiptPaper(order: order),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => printReceipt(order),
                    icon: const Icon(Icons.print_outlined, size: 16),
                    label: const Text('Print Receipt'),
                  ),
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _ReceiptQuickFilter {
  all('All'),
  today('Today'),
  yesterday('Yesterday'),
  thisWeek('This Week');

  const _ReceiptQuickFilter(this.label);

  final String label;

  bool matches(DateTime? value) {
    if (this == _ReceiptQuickFilter.all) {
      return true;
    }
    if (value == null) return false;
    final local = value.toLocal();
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfTomorrow = startOfToday.add(const Duration(days: 1));

    return switch (this) {
      _ReceiptQuickFilter.all => true,
      _ReceiptQuickFilter.today =>
        !local.isBefore(startOfToday) && local.isBefore(startOfTomorrow),
      _ReceiptQuickFilter.yesterday => () {
        final startOfYesterday = startOfToday.subtract(const Duration(days: 1));
        return !local.isBefore(startOfYesterday) &&
            local.isBefore(startOfToday);
      }(),
      _ReceiptQuickFilter.thisWeek => () {
        final startOfWeek = startOfToday.subtract(
          Duration(days: startOfToday.weekday - 1),
        );
        return !local.isBefore(startOfWeek) && local.isBefore(startOfTomorrow);
      }(),
    };
  }
}

class _ReceiptQuickFilterChip extends StatelessWidget {
  const _ReceiptQuickFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0x22D4A04A) : const Color(0x54120A07),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? const Color(0x55D4A04A) : _CashierUi.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _CashierUi.accentSoft : _CashierUi.textSecondary,
            fontSize: 11.4,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _ReceiptTransactionTile extends StatefulWidget {
  const _ReceiptTransactionTile({
    required this.order,
    required this.selected,
    required this.onTap,
  });

  final AdminOrder order;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ReceiptTransactionTile> createState() =>
      _ReceiptTransactionTileState();
}

class _ReceiptTransactionTileState extends State<_ReceiptTransactionTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final payment = order.payments.isNotEmpty ? order.payments.last : null;
    final createdAt = payment?.paidAt ?? order.createdAt ?? order.orderedAt;
    final highlighted = widget.selected || _hovered;

    return InkWell(
      onTap: widget.onTap,
      onHover: (value) => setState(() => _hovered = value),
      borderRadius: _CashierUi.radiusSm,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: highlighted
              ? const Color(0xFF18100B)
              : const Color(0xFF120A07),
          borderRadius: _CashierUi.radiusSm,
          border: Border.all(
            color: widget.selected
                ? const Color(0x55D4A04A)
                : highlighted
                ? const Color(0x28F5EDE0)
                : const Color(0x14F5EDE0),
          ),
          boxShadow: widget.selected ? _CashierUi.shadowSoft : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.orderNumber.isNotEmpty
                        ? order.orderNumber
                        : 'Order #${order.id}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _CashierUi.textPrimary,
                      fontSize: 13.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    order.displayCustomerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _CashierUi.textSecondary,
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    (order.guestPhone ?? '').isNotEmpty
                        ? order.guestPhone!
                        : 'No phone on file',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _CashierUi.textMuted,
                      fontSize: 11.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _peso(order.total),
                  style: const TextStyle(
                    color: _CashierUi.accentSoft,
                    fontSize: 13.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _title(payment?.method ?? order.paymentMethod ?? 'cash'),
                  style: const TextStyle(
                    color: _CashierUi.textSecondary,
                    fontSize: 11.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _timeLabel(createdAt),
                  style: const TextStyle(
                    color: _CashierUi.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptPaper extends StatelessWidget {
  const _ReceiptPaper({required this.order});

  final AdminOrder order;

  AdminOrderPayment? get _payment =>
      order.payments.isNotEmpty ? order.payments.last : null;

  @override
  Widget build(BuildContext context) {
    final createdAt = order.createdAt ?? order.orderedAt;
    final payment = _payment;
    final method = _title(payment?.method ?? order.paymentMethod ?? 'cash');
    final reference = payment?.referenceNumber ?? order.paymentReference ?? '-';
    final cashReceived = payment?.cashReceived;
    final changeAmount = payment?.changeAmount ?? order.paymentChangeAmount;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F2EA),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              'VALCO CAFE',
              style: TextStyle(
                color: Color(0xFF2E2118),
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.8,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'Premium service console',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF6E6256),
                fontSize: 11.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 4),
          if (createdAt != null)
            Center(
              child: Text(
                _timeLabel(createdAt),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF7D7064),
                  fontSize: 10.8,
                ),
              ),
            ),
          const SizedBox(height: 12),
          const _ReceiptDivider(),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'OFFICIAL RECEIPT',
              style: const TextStyle(
                color: Color(0xFF32241A),
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const _ReceiptDivider(),
          const SizedBox(height: 10),
          _ReceiptMetaRow(label: 'Order', value: order.orderNumber),
          if (order.queueNumber != null)
            _ReceiptMetaRow(label: 'Queue', value: 'Q${order.queueNumber}'),
          _ReceiptMetaRow(label: 'Customer', value: order.displayCustomerName),
          _ReceiptMetaRow(
            label: 'Source',
            value: _title(order.source ?? 'cashier'),
          ),
          _ReceiptMetaRow(
            label: 'Type',
            value: _title(
              order.fulfillmentType ?? order.orderType ?? 'dine_in',
            ),
          ),
          _ReceiptMetaRow(label: 'Status', value: _title(order.status)),
          _ReceiptMetaRow(label: 'Payment', value: method),
          _ReceiptMetaRow(label: 'Reference', value: reference),
          const SizedBox(height: 12),
          const _ReceiptDivider(),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Item',
                  style: TextStyle(
                    color: Color(0xFF4A3A2B),
                    fontSize: 12.4,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                'Total',
                style: TextStyle(
                  color: Color(0xFF4A3A2B),
                  fontSize: 12.4,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ReceiptItemRow(item: item),
            ),
          ),
          const SizedBox(height: 4),
          const _ReceiptDivider(),
          const SizedBox(height: 12),
          _ReceiptAmountRow(label: 'Subtotal', value: _peso(order.subtotal)),
          if (order.deliveryFee > 0)
            _ReceiptAmountRow(
              label: 'Delivery Fee',
              value: _peso(order.deliveryFee),
            ),
          _ReceiptAmountRow(
            label: 'Total',
            value: _peso(order.total),
            emphasized: true,
          ),
          if (cashReceived != null)
            _ReceiptAmountRow(label: 'Cash', value: _peso(cashReceived)),
          if (changeAmount != null)
            _ReceiptAmountRow(label: 'Change', value: _peso(changeAmount)),
          if ((order.notes ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            const _ReceiptDivider(),
            const SizedBox(height: 10),
            Text(
              'Notes',
              style: const TextStyle(
                color: Color(0xFF4A3A2B),
                fontSize: 12.4,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              order.notes!,
              style: const TextStyle(
                color: Color(0xFF3B2D22),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 14),
          const _ReceiptDivider(),
          const SizedBox(height: 14),
          const Center(
            child: Text(
              'THANK YOU!',
              style: TextStyle(
                color: Color(0xFF312318),
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'Please come again.',
              style: TextStyle(
                color: Color(0xFF6E6256),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptDivider extends StatelessWidget {
  const _ReceiptDivider();

  @override
  Widget build(BuildContext context) {
    return const Text(
      '********************************',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Color(0xFF5A4A3B),
        fontSize: 11.5,
        letterSpacing: 1.2,
        fontFamily: 'monospace',
      ),
    );
  }
}

class _ReceiptMetaRow extends StatelessWidget {
  const _ReceiptMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF6F6458),
                fontSize: 12.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF2E2118),
                fontSize: 12.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItemRow extends StatelessWidget {
  const _ReceiptItemRow({required this.item});

  final AdminOrderItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.quantity} x ${item.itemName}',
                style: const TextStyle(
                  color: Color(0xFF2E2118),
                  fontSize: 13.2,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              if ((item.notes ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    item.notes!,
                    style: const TextStyle(
                      color: Color(0xFF776B60),
                      fontSize: 11.8,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          _peso(item.lineTotal),
          style: const TextStyle(
            color: Color(0xFF2E2118),
            fontSize: 13.2,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ReceiptAmountRow extends StatelessWidget {
  const _ReceiptAmountRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: emphasized ? 8 : 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: emphasized
                    ? const Color(0xFF23170F)
                    : const Color(0xFF5F5348),
                fontSize: emphasized ? 14.6 : 12.8,
                fontWeight: emphasized ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: emphasized
                  ? const Color(0xFF23170F)
                  : const Color(0xFF2E2118),
              fontSize: emphasized ? 16.2 : 13.2,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _CashierShiftPage extends StatefulWidget {
  const _CashierShiftPage({required this.authController});

  final AuthController authController;

  @override
  State<_CashierShiftPage> createState() => _CashierShiftPageState();
}

class _CashierShiftPageState extends State<_CashierShiftPage> {
  late Future<CashierShiftData> _future;
  bool _shiftClosed = false;
  CashierShiftData? _finalizedData;

  @override
  void initState() {
    super.initState();
    _future = _fetchShift();
  }

  Future<CashierShiftData> _fetchShift() {
    return widget.authController.apiService.fetchCashierShift(
      widget.authController.token!,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _fetchShift();
    });
    await _future;
  }

  Future<void> _confirmEndShift(CashierShiftData data) async {
    final shouldEnd = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF17100B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'End Shift',
            style: TextStyle(color: _CashierUi.textPrimary),
          ),
          content: const Text(
            'Are you sure you want to end this shift?',
            style: TextStyle(color: _CashierUi.textSecondary, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('End Shift'),
            ),
          ],
        );
      },
    );

    if (shouldEnd != true || !mounted) return;

    setState(() {
      _shiftClosed = true;
      _finalizedData = data;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CashierShiftData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const _CashierLoadingPanel(
            title: 'Loading shift view',
            message: 'Pulling current cashier session details.',
          );
        }

        if (snapshot.hasError) {
          return _ErrorPanel(
            message: _message(snapshot.error!),
            onRetry: _refresh,
          );
        }

        final liveData = snapshot.data!;
        final data = _shiftClosed ? (_finalizedData ?? liveData) : liveData;
        final cashTotal = _shiftPaymentTotal(data, 'cash');
        final cardTotal = _shiftPaymentTotal(data, 'card');
        final eWalletTotal = _shiftPaymentTotal(data, 'e_wallet');
        final nonCashTotal = cardTotal + eWalletTotal;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: _SectionTitle(
                    eyebrow: 'SHIFT REPORT',
                    title: 'Shift Report',
                    subtitle:
                        'View current shift performance, payments, and end-of-day summary.',
                  ),
                ),
                const SizedBox(width: 12),
                if (!_shiftClosed)
                  OutlinedButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh'),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 980;
                final cardWidth = compact
                    ? (constraints.maxWidth - 14) / 2
                    : (constraints.maxWidth - (14 * 3)) / 4;

                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _ShiftSummaryCard(
                      width: cardWidth,
                      label: 'Orders Handled',
                      value: '${data.ordersHandled}',
                      icon: Icons.receipt_long_outlined,
                    ),
                    _ShiftSummaryCard(
                      width: cardWidth,
                      label: 'Sales Total',
                      value: _peso(data.salesTotal),
                      icon: Icons.payments_outlined,
                    ),
                    _ShiftSummaryCard(
                      width: cardWidth,
                      label: 'Cash Collected',
                      value: _peso(cashTotal),
                      icon: Icons.point_of_sale_outlined,
                    ),
                    _ShiftSummaryCard(
                      width: cardWidth,
                      label: 'Non-Cash',
                      value: _peso(nonCashTotal),
                      icon: Icons.credit_card_outlined,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ShiftSectionTitle(title: 'Current Shift Info'),
                            const SizedBox(height: 12),
                            _ShiftInfoRow(
                              label: 'Cashier Name',
                              value: data.cashier.name,
                            ),
                            _ShiftInfoRow(
                              label: 'Shift Start Time',
                              value: _timeLabel(data.shiftStartTime),
                            ),
                            _ShiftInfoRow(
                              label: 'Shift Date',
                              value: data.shiftDate,
                            ),
                            _ShiftInfoRow(
                              label: 'Status',
                              value: _shiftClosed ? 'LOCKED' : 'ACTIVE',
                              valueColor: _shiftClosed
                                  ? _CashierUi.warning
                                  : _CashierUi.success,
                            ),
                            const SizedBox(height: 18),
                            const Divider(color: _CashierUi.border, height: 1),
                            const SizedBox(height: 18),
                            _ShiftSectionTitle(title: 'Payment Breakdown'),
                            const SizedBox(height: 12),
                            _ShiftPaymentBreakdownSection(data: data),
                            const SizedBox(height: 18),
                            const Divider(color: _CashierUi.border, height: 1),
                            const SizedBox(height: 18),
                            _ShiftSectionTitle(title: 'Recent Transactions'),
                            const SizedBox(height: 12),
                            _ShiftRecentTransactionsSection(
                              transactions: data.recentTransactions,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      decoration: BoxDecoration(
                        color: const Color(0x54120A07),
                        borderRadius: _CashierUi.radiusMd,
                        border: Border.all(color: _CashierUi.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _shiftClosed
                                  ? 'Shift closed. Final totals are locked for this session view.'
                                  : 'Review totals before closing the shift.',
                              style: const TextStyle(
                                color: _CashierUi.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          if (!_shiftClosed)
                            FilledButton(
                              onPressed: () => _confirmEndShift(data),
                              child: const Text('End Shift'),
                            )
                          else
                            FilledButton.icon(
                              onPressed: () => printShiftReport(data),
                              icon: const Icon(Icons.print_outlined),
                              label: const Text('Print Shift Report'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ShiftSummaryCard extends StatelessWidget {
  const _ShiftSummaryCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: const Color(0x54120A07),
          borderRadius: _CashierUi.radiusMd,
          border: Border.all(color: _CashierUi.border),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0x1FD4A04A),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: _CashierUi.accentSoft),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _CashierUi.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _CashierUi.textMuted,
                      fontSize: 11.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShiftSectionTitle extends StatelessWidget {
  const _ShiftSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: _CashierUi.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _ShiftInfoRow extends StatelessWidget {
  const _ShiftInfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              label,
              style: const TextStyle(
                color: _CashierUi.textMuted,
                fontSize: 12.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? _CashierUi.textPrimary,
                fontSize: 13.2,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShiftPaymentBreakdownSection extends StatelessWidget {
  const _ShiftPaymentBreakdownSection({required this.data});

  final CashierShiftData data;

  @override
  Widget build(BuildContext context) {
    if (data.salesTotal <= 0 || data.paymentBreakdown.isEmpty) {
      return const Text(
        'Waiting for first transaction',
        style: TextStyle(color: _CashierUi.textSecondary, height: 1.35),
      );
    }

    final rows = <Map<String, dynamic>>[
      {'label': 'Cash', 'amount': _shiftPaymentTotal(data, 'cash')},
      {'label': 'Card', 'amount': _shiftPaymentTotal(data, 'card')},
      {'label': 'E-Wallet', 'amount': _shiftPaymentTotal(data, 'e_wallet')},
    ];

    return Column(
      children: [
        for (final row in rows) ...[
          _ShiftPaymentRow(
            label: row['label'] as String,
            amount: row['amount'] as double,
            total: data.salesTotal,
          ),
          if (row != rows.last) const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        const Divider(color: _CashierUi.border, height: 1),
        const SizedBox(height: 12),
        _TotalRow(
          label: 'Total',
          value: _peso(data.salesTotal),
          emphasized: true,
        ),
      ],
    );
  }
}

class _ShiftPaymentRow extends StatelessWidget {
  const _ShiftPaymentRow({
    required this.label,
    required this.amount,
    required this.total,
  });

  final String label;
  final double amount;
  final double total;

  @override
  Widget build(BuildContext context) {
    final percent = total <= 0 ? 0 : (amount / total) * 100;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _CashierUi.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          _peso(amount),
          style: const TextStyle(
            color: _CashierUi.textPrimary,
            fontSize: 13.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 54,
          child: Text(
            '${percent.toStringAsFixed(0)}%',
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: _CashierUi.textMuted,
              fontSize: 11.8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ShiftRecentTransactionsSection extends StatelessWidget {
  const _ShiftRecentTransactionsSection({required this.transactions});

  final List<CashierShiftTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const Text(
        'Transactions will appear here once sales are made.',
        style: TextStyle(color: _CashierUi.textSecondary, height: 1.35),
      );
    }

    return Column(
      children: [
        for (var index = 0; index < transactions.length; index++) ...[
          _ShiftTransactionRow(transaction: transactions[index]),
          if (index < transactions.length - 1) ...[
            const SizedBox(height: 10),
            const Divider(color: _CashierUi.border, height: 1),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _ShiftTransactionRow extends StatelessWidget {
  const _ShiftTransactionRow({required this.transaction});

  final CashierShiftTransaction transaction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                transaction.orderNumber.isNotEmpty
                    ? transaction.orderNumber
                    : 'Order #${transaction.orderId}',
                style: const TextStyle(
                  color: _CashierUi.textPrimary,
                  fontSize: 13.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _title(transaction.paymentType),
                style: const TextStyle(
                  color: _CashierUi.textMuted,
                  fontSize: 11.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _peso(transaction.amount),
              style: const TextStyle(
                color: _CashierUi.accentSoft,
                fontSize: 13.2,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _timeLabel(transaction.paidAt),
              style: const TextStyle(
                color: _CashierUi.textMuted,
                fontSize: 11.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CashierProfilePage extends StatefulWidget {
  const _CashierProfilePage({
    required this.authController,
    required this.onLogout,
  });

  final AuthController authController;
  final Future<void> Function() onLogout;

  @override
  State<_CashierProfilePage> createState() => _CashierProfilePageState();
}

class _CashierProfilePageState extends State<_CashierProfilePage> {
  Future<CashierShiftData?>? _shiftFuture;

  @override
  void initState() {
    super.initState();
    _shiftFuture = _fetchShift();
  }

  Future<CashierShiftData?> _fetchShift() async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) return null;

    try {
      return await widget.authController.apiService.fetchCashierShift(token);
    } catch (_) {
      return null;
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty || !mounted) return;

    await showDialog<void>(
      context: context,
      builder: (context) =>
          _CashierChangePasswordDialog(authController: widget.authController),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user!;

    return FutureBuilder<CashierShiftData?>(
      future: _shiftFuture,
      builder: (context, snapshot) {
        final shiftData = snapshot.data;
        final shiftStarted = shiftData?.shiftStartTime != null;
        final loggedInSince = shiftData?.shiftStartTime;
        final lastLogin = loggedInSince ?? user.createdAt;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: _Panel(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionTitle(
                      title: 'Profile',
                      subtitle:
                          'View account identity, current session, and essential cashier actions.',
                    ),
                    const SizedBox(height: 22),
                    const _ProfileSectionTitle(title: 'Account Information'),
                    const SizedBox(height: 12),
                    _ProfileDetailRow(label: 'Name', value: user.name),
                    _ProfileDetailRow(label: 'Email', value: user.email),
                    _ProfileDetailRow(label: 'Phone', value: user.phone ?? '-'),
                    _ProfileDetailRow(label: 'Role', value: user.roleLabel),
                    _ProfileDetailRow(
                      label: 'Status',
                      value: user.isActive ? 'Active' : 'Inactive',
                      valueColor: user.isActive
                          ? _CashierUi.success
                          : _CashierUi.warning,
                    ),
                    const SizedBox(height: 18),
                    const Divider(color: _CashierUi.border, height: 1),
                    const SizedBox(height: 18),
                    const _ProfileSectionTitle(title: 'Session'),
                    const SizedBox(height: 12),
                    const _ProfileDetailRow(
                      label: 'Current Status',
                      value: 'Active',
                      valueColor: _CashierUi.success,
                    ),
                    _ProfileDetailRow(
                      label: 'Logged in since',
                      value: _timeLabel(loggedInSince),
                    ),
                    _ProfileDetailRow(
                      label: 'Shift status',
                      value: shiftStarted ? 'Active' : 'Not started',
                      valueColor: shiftStarted
                          ? _CashierUi.success
                          : _CashierUi.textSecondary,
                    ),
                    _ProfileDetailRow(
                      label: 'Last Login',
                      value: _timeLabel(lastLogin),
                    ),
                    const SizedBox(height: 18),
                    const Divider(color: _CashierUi.border, height: 1),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _showChangePasswordDialog,
                          icon: const Icon(Icons.lock_outline),
                          label: const Text('Change Password'),
                        ),
                        FilledButton.icon(
                          onPressed: widget.onLogout,
                          icon: const Icon(Icons.logout),
                          label: const Text('Logout'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileSectionTitle extends StatelessWidget {
  const _ProfileSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: _CashierUi.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  const _ProfileDetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 168,
            child: Text(
              label,
              style: const TextStyle(
                color: _CashierUi.textMuted,
                fontSize: 12.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? _CashierUi.textPrimary,
                fontSize: 13.6,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CashierChangePasswordDialog extends StatefulWidget {
  const _CashierChangePasswordDialog({required this.authController});

  final AuthController authController;

  @override
  State<_CashierChangePasswordDialog> createState() =>
      _CashierChangePasswordDialogState();
}

class _CashierChangePasswordDialogState
    extends State<_CashierChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _currentPasswordController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _confirmPasswordController;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final token = widget.authController.token;
    if (token == null || token.isEmpty) return;

    setState(() => _submitting = true);

    try {
      await widget.authController.apiService.changeCustomerPassword(
        token: token,
        currentPassword: _currentPasswordController.text.trim(),
        newPassword: _newPasswordController.text.trim(),
        newPasswordConfirmation: _confirmPasswordController.text.trim(),
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_message(error))));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF17100B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Change Password',
        style: TextStyle(color: _CashierUi.textPrimary),
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _currentPasswordController,
                obscureText: true,
                decoration: _cashierSoftInputDecoration(
                  hintText: 'Current password',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter your current password';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newPasswordController,
                obscureText: true,
                decoration: _cashierSoftInputDecoration(
                  hintText: 'New password',
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 8) {
                    return 'Use at least 8 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: _cashierSoftInputDecoration(
                  hintText: 'Confirm new password',
                ),
                validator: (value) {
                  if (value != _newPasswordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Saving...' : 'Update Password'),
        ),
      ],
    );
  }
}

class _CashierNewOrderPage extends StatefulWidget {
  const _CashierNewOrderPage({required this.authController});

  final AuthController authController;

  @override
  State<_CashierNewOrderPage> createState() => _CashierNewOrderPageState();
}

class _CashierNewOrderPageState extends State<_CashierNewOrderPage> {
  late Future<List<MenuPreviewItem>> _menuFuture;
  final TextEditingController _menuSearchController = TextEditingController();
  final TextEditingController _guestNameController = TextEditingController();
  final TextEditingController _guestPhoneController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _cashReceivedController = TextEditingController();
  final Map<int, _CartItem> _cart = {};

  String _activeCategory = 'All';
  String _orderType = 'dine_in';
  String _paymentMethod = 'cash';
  bool _markPaid = true;
  bool _showCustomerDetails = false;
  bool _submitting = false;

  static const double _compactFieldHeight = 40;

  @override
  void initState() {
    super.initState();
    _menuFuture = widget.authController.apiService.fetchMenuPreview();
    _menuSearchController.addListener(() => setState(() {}));
    _cashReceivedController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _menuSearchController.dispose();
    _guestNameController.dispose();
    _guestPhoneController.dispose();
    _notesController.dispose();
    _referenceController.dispose();
    _cashReceivedController.dispose();
    for (final item in _cart.values) {
      item.notesController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MenuPreviewItem>>(
      future: _menuFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const _CashierLoadingPanel(
            title: 'Loading order builder',
            message: 'Preparing menu and cashier-only order tools.',
          );
        }

        if (snapshot.hasError) {
          return _ErrorPanel(
            message: _message(snapshot.error!),
            onRetry: () => setState(
              () => _menuFuture = widget.authController.apiService
                  .fetchMenuPreview(),
            ),
          );
        }

        final menuItems = snapshot.data ?? const <MenuPreviewItem>[];
        final availableItems = menuItems
            .where((item) => item.isAvailable)
            .toList(growable: false);
        final categories =
            <String>{
              'All',
              ...availableItems
                  .map((item) => item.categoryName?.trim() ?? '')
                  .where((name) => name.isNotEmpty),
            }.toList()..sort((a, b) {
              if (a == 'All') return -1;
              if (b == 'All') return 1;
              return a.compareTo(b);
            });
        if (!categories.contains(_activeCategory)) {
          _activeCategory = 'All';
        }
        final search = _menuSearchController.text.trim().toLowerCase();
        final filteredItems = availableItems
            .where((item) {
              final matchesCategory =
                  _activeCategory == 'All' ||
                  (item.categoryName?.trim() ?? '') == _activeCategory;
              final haystack =
                  '${item.name} ${item.description ?? ''} ${item.categoryName ?? ''}'
                      .toLowerCase();
              final matchesSearch = search.isEmpty || haystack.contains(search);
              return matchesCategory && matchesSearch;
            })
            .toList(growable: false);
        final total = _cart.values.fold<double>(
          0,
          (sum, item) => sum + item.menuItem.price * item.quantity,
        );
        final cashReceived =
            double.tryParse(_cashReceivedController.text.trim()) ?? 0;
        final changeAmount = cashReceived - total;

        return LayoutBuilder(
          builder: (context, constraints) {
            const horizontalGap = 18.0;
            final preferredCartWidth = constraints.maxWidth * 0.29;
            final adaptiveCartWidth = preferredCartWidth.clamp(320.0, 420.0);
            final adaptiveMenuWidth =
                constraints.maxWidth - adaptiveCartWidth - horizontalGap;
            final splitLayout =
                constraints.maxWidth >= 980 && adaptiveMenuWidth >= 420;
            const cartFieldHeight = 36.0;
            final cartWidth = splitLayout
                ? adaptiveCartWidth
                : constraints.maxWidth;
            final menuWidth = splitLayout
                ? constraints.maxWidth - cartWidth - horizontalGap
                : constraints.maxWidth;
            final menuColumns = !splitLayout
                ? 2
                : menuWidth >= 1120
                ? 3
                : menuWidth >= 560
                ? 2
                : 1;
            final menuSpacing = splitLayout ? 12.0 : 7.0;
            final menuCardWidth =
                (menuWidth - (menuSpacing * (menuColumns - 1))) / menuColumns;
            final menuCardHeight = splitLayout ? 168.0 : 154.0;
            final menuCardAspectRatio = menuCardWidth / menuCardHeight;
            final menuPane = _Panel(
              padding: const EdgeInsets.fromLTRB(11, 11, 11, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'New Order',
                    style: TextStyle(
                      color: _CashierUi.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: _compactFieldHeight,
                          child: TextField(
                            controller: _menuSearchController,
                            style: const TextStyle(
                              color: _CashierUi.inputInk,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: _cashierSoftInputDecoration(
                              hintText: 'Search menu...',
                              prefixIcon: Icons.search,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x66120A07),
                          borderRadius: _CashierUi.radiusSm,
                          border: Border.all(color: _CashierUi.border),
                        ),
                        child: Text(
                          '${filteredItems.length} items',
                          style: const TextStyle(
                            color: _CashierUi.textSecondary,
                            fontSize: 12.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  SizedBox(
                    height: 31,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return _CategoryChip(
                          label: category,
                          selected: _activeCategory == category,
                          onTap: () =>
                              setState(() => _activeCategory = category),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 7),
                  Expanded(
                    child: filteredItems.isEmpty
                        ? const _CompactEmptyState(
                            title: 'No matching items',
                            message:
                                'Try another search term or switch categories.',
                          )
                        : GridView.builder(
                            padding: EdgeInsets.zero,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: menuColumns,
                                  mainAxisSpacing: menuSpacing,
                                  crossAxisSpacing: menuSpacing,
                                  childAspectRatio: menuCardAspectRatio,
                                ),
                            itemCount: filteredItems.length,
                            itemBuilder: (context, index) {
                              final item = filteredItems[index];
                              return _MenuItemCard(
                                key: ValueKey(
                                  'cashier-menu-${item.id}-${item.imageUrl}',
                                ),
                                item: item,
                                onAdd: () => _addMenuItem(item),
                                onCustomize: () => _openQuickCustomize(item),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
            final cartPane = _Panel(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: LayoutBuilder(
                builder: (context, cartConstraints) {
                  final shortCart = cartConstraints.maxHeight < 620;
                  final veryShortCart = cartConstraints.maxHeight < 500;
                  final headerGap = veryShortCart ? 5.0 : 7.0;
                  final customerDetailsHeight = _showCustomerDetails
                      ? (veryShortCart ? 80.0 : 88.0)
                      : 0.0;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Cart',
                              style: TextStyle(
                                color: _CashierUi.textPrimary,
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
                          ),
                          Text(
                            '${_cart.length} items',
                            style: const TextStyle(
                              color: _CashierUi.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: headerGap),
                      InkWell(
                        onTap: () => setState(
                          () => _showCustomerDetails = !_showCustomerDetails,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: veryShortCart ? 9 : 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A110D),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0x22F5EDE0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.person_outline,
                                color: _CashierUi.accentSoft,
                                size: 15,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Add Customer Details',
                                  style: TextStyle(
                                    color: _CashierUi.textPrimary,
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                _showCustomerDetails
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                color: _CashierUi.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showCustomerDetails) ...[
                        SizedBox(height: veryShortCart ? 4 : 5),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: customerDetailsHeight,
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A110D),
                              borderRadius: _CashierUi.radiusMd,
                              border: Border.all(
                                color: const Color(0x22F5EDE0),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 31,
                                        child: TextField(
                                          controller: _guestNameController,
                                          style: const TextStyle(
                                            color: _CashierUi.inputInk,
                                            fontSize: 12.2,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          decoration:
                                              _cashierSoftInputDecoration(
                                                hintText: 'Name',
                                              ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: SizedBox(
                                        height: 31,
                                        child: TextField(
                                          controller: _guestPhoneController,
                                          style: const TextStyle(
                                            color: _CashierUi.inputInk,
                                            fontSize: 12.2,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          decoration:
                                              _cashierSoftInputDecoration(
                                                hintText: 'Phone',
                                              ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                SizedBox(
                                  height: 31,
                                  child: TextField(
                                    controller: _notesController,
                                    maxLines: 1,
                                    style: const TextStyle(
                                      color: _CashierUi.inputInk,
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: _cashierSoftInputDecoration(
                                      hintText: 'Notes',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: headerGap),
                      Expanded(
                        child: _cart.isEmpty
                            ? const Align(
                                alignment: Alignment.topLeft,
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(2, 2, 2, 0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Cart is empty',
                                        style: TextStyle(
                                          color: _CashierUi.textPrimary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 3),
                                      Text(
                                        'Add menu items to begin this order.',
                                        style: TextStyle(
                                          color: _CashierUi.textSecondary,
                                          fontSize: 12.2,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : Scrollbar(
                                thumbVisibility: shortCart,
                                child: ListView.separated(
                                  padding: EdgeInsets.zero,
                                  itemCount: _cart.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 5),
                                  itemBuilder: (context, index) {
                                    final item = _cart.values.elementAt(index);
                                    return _CartLine(
                                      item: item,
                                      onChanged: () => setState(() {}),
                                      onRemove: () => _removeCartItem(item),
                                    );
                                  },
                                ),
                              ),
                      ),
                      SizedBox(height: headerGap),
                      _CartFooterPane(
                        compactFieldHeight: cartFieldHeight,
                        orderType: _orderType,
                        paymentMethod: _paymentMethod,
                        referenceController: _referenceController,
                        cashReceivedController: _cashReceivedController,
                        total: total,
                        changeAmount: changeAmount,
                        cartIsEmpty: _cart.isEmpty,
                        submitting: _submitting,
                        dense: shortCart,
                        onOrderTypeChanged: (value) {
                          if (value != null) {
                            setState(() => _orderType = value);
                          }
                        },
                        onPaymentMethodChanged: (value) =>
                            setState(() => _paymentMethod = value),
                        onPayNow: () => _submitOrder(total),
                      ),
                    ],
                  );
                },
              ),
            );

            if (!splitLayout) {
              return Column(
                children: [
                  Expanded(flex: 6, child: menuPane),
                  const SizedBox(height: 14),
                  Expanded(flex: 5, child: cartPane),
                ],
              );
            }

            return SizedBox.expand(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 8, child: menuPane),
                  const SizedBox(width: horizontalGap),
                  SizedBox(width: cartWidth, child: cartPane),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _addMenuItem(MenuPreviewItem item) {
    setState(() {
      _cart.update(
        item.id,
        (existing) => existing..quantity += 1,
        ifAbsent: () => _CartItem(menuItem: item),
      );
    });
  }

  void _removeCartItem(_CartItem item) {
    setState(() {
      item.notesController.dispose();
      _cart.remove(item.menuItem.id);
    });
  }

  Future<void> _openQuickCustomize(MenuPreviewItem item) async {
    final existing = _cart[item.id];
    final result = await showDialog<_QuickCustomizeResult>(
      context: context,
      builder: (context) => _QuickCustomizeDialog(
        item: item,
        initialQuantity: existing?.quantity ?? 1,
        initialNotes: existing?.notesController.text ?? '',
      ),
    );
    if (result == null) return;

    setState(() {
      final cartItem = _cart.putIfAbsent(
        item.id,
        () => _CartItem(menuItem: item),
      );
      cartItem.quantity = result.quantity;
      cartItem.notesController.text = result.notes;
    });
  }

  Future<void> _submitOrder(double total) async {
    setState(() => _submitting = true);

    try {
      final order = await widget.authController.apiService.createCashierOrder(
        token: widget.authController.token!,
        customerName: _guestNameController.text.trim(),
        customerPhone: _guestPhoneController.text.trim(),
        customerNotes: _notesController.text.trim(),
        guestName: _guestNameController.text.trim(),
        guestPhone: _guestPhoneController.text.trim(),
        pickupName: _guestNameController.text.trim(),
        notes: _notesController.text.trim(),
        orderType: _orderType,
        items: _cart.values
            .map(
              (item) => {
                'menu_item_id': item.menuItem.id,
                'quantity': item.quantity,
                if (item.notesController.text.trim().isNotEmpty)
                  'notes': item.notesController.text.trim(),
              },
            )
            .toList(),
        payment: {
          'method': _paymentMethod,
          'amount': total,
          'status': _markPaid ? 'paid' : 'pending',
          if (_referenceController.text.trim().isNotEmpty)
            'reference': _referenceController.text.trim(),
        },
      );

      if (!mounted) return;

      _resetOrderScreen();

      await showDialog<void>(
        context: context,
        builder: (context) => _OrderSuccessDialog(order: order),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_message(error))));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _resetOrderScreen() {
    setState(() {
      for (final item in _cart.values) {
        item.notesController.dispose();
      }
      _cart.clear();
      _menuSearchController.clear();
      _guestNameController.clear();
      _guestPhoneController.clear();
      _notesController.clear();
      _referenceController.clear();
      _cashReceivedController.clear();
      _activeCategory = 'All';
      _paymentMethod = 'cash';
      _orderType = 'dine_in';
      _markPaid = true;
      _showCustomerDetails = false;
    });
  }
}

class _OrderSuccessDialog extends StatelessWidget {
  const _OrderSuccessDialog({required this.order});

  final AdminOrder order;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF17100B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(
        'Payment confirmed for ${order.orderNumber}',
        style: const TextStyle(color: Color(0xFFF5EDE0)),
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Payment has been captured. The order is now marked paid and visible to the barista.',
                style: TextStyle(color: Color(0xCCF5EDE0), height: 1.4),
              ),
              const SizedBox(height: 14),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: _ReceiptPaper(order: order),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton.icon(
          onPressed: () => printReceipt(order),
          icon: const Icon(Icons.print_outlined),
          label: const Text('Print Receipt'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Next Order'),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? const Color(0x2AD4A04A) : const Color(0xFF120A07),
          border: Border.all(
            color: selected ? const Color(0x80D4A04A) : const Color(0x18F5EDE0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFFF6D79A)
                    : const Color(0xCCF5EDE0),
                fontSize: 12.2,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartFooterPane extends StatelessWidget {
  const _CartFooterPane({
    required this.compactFieldHeight,
    required this.orderType,
    required this.paymentMethod,
    required this.referenceController,
    required this.cashReceivedController,
    required this.total,
    required this.changeAmount,
    required this.cartIsEmpty,
    required this.submitting,
    this.dense = false,
    required this.onOrderTypeChanged,
    required this.onPaymentMethodChanged,
    required this.onPayNow,
  });

  final double compactFieldHeight;
  final String orderType;
  final String paymentMethod;
  final TextEditingController referenceController;
  final TextEditingController cashReceivedController;
  final double total;
  final double changeAmount;
  final bool cartIsEmpty;
  final bool submitting;
  final bool dense;
  final ValueChanged<String?> onOrderTypeChanged;
  final ValueChanged<String> onPaymentMethodChanged;
  final VoidCallback onPayNow;

  @override
  Widget build(BuildContext context) {
    final verticalGap = dense ? 4.0 : 6.0;
    final fieldHeight = dense ? compactFieldHeight - 2 : compactFieldHeight;
    final buttonHeight = dense ? 30.0 : 34.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(6, dense ? 5 : 7, 6, dense ? 6 : 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1B12), Color(0xFF21140E)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x4AD4A04A)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 7, bottom: dense ? 2 : 4),
            child: Text(
              'Fulfillment',
              style: TextStyle(
                color: _CashierUi.accent,
                fontSize: dense ? 9.8 : 10.8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: fieldHeight,
            child: _CartDropdownField(
              value: orderType,
              dense: dense,
              items: const [
                DropdownMenuItem(value: 'dine_in', child: Text('Dine In')),
                DropdownMenuItem(value: 'pickup', child: Text('Pickup')),
              ],
              onChanged: onOrderTypeChanged,
            ),
          ),
          SizedBox(height: verticalGap),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              _PaymentMethodChip(
                label: 'Cash',
                selected: paymentMethod == 'cash',
                onTap: () => onPaymentMethodChanged('cash'),
                icon: Icons.payments_outlined,
                dense: dense,
              ),
              _PaymentMethodChip(
                label: 'E Wallet',
                selected: paymentMethod == 'e_wallet',
                onTap: () => onPaymentMethodChanged('e_wallet'),
                icon: Icons.account_balance_wallet_outlined,
                dense: dense,
              ),
            ],
          ),
          SizedBox(height: verticalGap),
          SizedBox(
            width: double.infinity,
            height: fieldHeight,
            child: paymentMethod == 'cash'
                ? _CartTextField(
                    controller: cashReceivedController,
                    dense: dense,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    hintText: 'Cash Received',
                  )
                : _CartTextField(
                    controller: referenceController,
                    dense: dense,
                    hintText: 'Reference / Transaction ID',
                  ),
          ),
          SizedBox(height: verticalGap),
          _CartFooterTotal(
            total: total,
            paymentMethod: paymentMethod,
            changeAmount: changeAmount,
            dense: dense,
          ),
          SizedBox(height: dense ? 4 : 7),
          SizedBox(
            width: double.infinity,
            height: buttonHeight,
            child: FilledButton(
              onPressed: submitting || cartIsEmpty ? null : onPayNow,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD4A04A),
                disabledBackgroundColor: const Color(0x33100A07),
                foregroundColor: const Color(0xFF2C1809),
                disabledForegroundColor: const Color(0x55F5EDE0),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                textStyle: TextStyle(
                  fontSize: dense ? 10.8 : 11.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Pay Now'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  const _MenuItemCard({
    super.key,
    required this.item,
    required this.onAdd,
    required this.onCustomize,
  });

  final MenuPreviewItem item;
  final VoidCallback onAdd;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onAdd,
        borderRadius: _CashierUi.radiusMd,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF18100B), Color(0xFF120A07)],
            ),
            borderRadius: _CashierUi.radiusMd,
            border: Border.all(color: const Color(0x18F5EDE0)),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                Image.network(
                  item.imageUrl!,
                  fit: BoxFit.cover,
                  webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                  errorBuilder: (context, error, stackTrace) =>
                      _CashierMenuImageFallback(item: item),
                )
              else
                _CashierMenuImageFallback(item: item),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [
                      Color(0xF4100906),
                      Color(0xC6120A07),
                      Color(0x55120A07),
                    ],
                    stops: [0.0, 0.56, 1.0],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFF5EDE0),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              height: 1.08,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            _peso(item.price),
                            style: const TextStyle(
                              color: Color(0xFFF2DFC1),
                              fontSize: 15.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        InkWell(
                          onTap: onCustomize,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(6.5),
                            decoration: BoxDecoration(
                              color: const Color(0x30120A07),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0x35F5EDE0),
                              ),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              size: 15,
                              color: _CashierUi.accentSoft,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0x40D4A04A),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0x70D4A04A)),
                          ),
                          child: const Icon(
                            Icons.add,
                            color: AppTheme.goldLight,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CashierMenuImageFallback extends StatelessWidget {
  const _CashierMenuImageFallback({required this.item});

  final MenuPreviewItem item;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1B12), Color(0xFF18100B)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFF2DFC1),
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ),
      ),
    );
  }
}

class _CartFooterTotal extends StatelessWidget {
  const _CartFooterTotal({
    required this.total,
    required this.paymentMethod,
    required this.changeAmount,
    this.dense = false,
  });

  final double total;
  final String paymentMethod;
  final double changeAmount;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TOTAL',
          style: TextStyle(
            color: _CashierUi.textMuted,
            fontSize: 9.8,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        SizedBox(height: dense ? 1 : 2),
        Text(
          _peso(total),
          style: TextStyle(
            color: _CashierUi.textPrimary,
            fontSize: dense ? 16.5 : 18,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        SizedBox(height: dense ? 0.5 : 1),
        Text(
          paymentMethod == 'cash'
              ? 'Change: ${changeAmount >= 0 ? _peso(changeAmount) : '- ${_peso(changeAmount.abs())}'}'
              : 'Ready for payment',
          style: TextStyle(
            color: paymentMethod == 'cash'
                ? (changeAmount >= 0 ? _CashierUi.success : _CashierUi.warning)
                : _CashierUi.textSecondary,
            fontSize: dense ? 9.8 : 10.4,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CartDropdownField extends StatelessWidget {
  const _CartDropdownField({
    required this.value,
    required this.items,
    required this.onChanged,
    this.dense = false,
  });

  final String value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _CashierUi.inputSurface,
        borderRadius: BorderRadius.circular(dense ? 14 : 16),
        border: Border.all(color: const Color(0xFFD4A04A), width: 1.2),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: dense ? 9 : 11),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            borderRadius: BorderRadius.circular(dense ? 14 : 16),
            dropdownColor: _CashierUi.inputSurface,
            style: TextStyle(
              color: _CashierUi.inputInk,
              fontSize: dense ? 11.2 : 12,
              fontWeight: FontWeight.w500,
            ),
            icon: Icon(
              Icons.arrow_drop_down,
              color: _CashierUi.inputHint,
              size: dense ? 16 : 18,
            ),
            items: items,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}

class _CartTextField extends StatelessWidget {
  const _CartTextField({
    required this.controller,
    required this.hintText,
    this.dense = false,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String hintText;
  final bool dense;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(
        color: _CashierUi.inputInk,
        fontSize: dense ? 11.2 : 12,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: _CashierUi.inputHint,
          fontSize: dense ? 11.2 : 12,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: _CashierUi.inputSurface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: dense ? 12 : 13,
          vertical: dense ? 6 : 7,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(dense ? 14 : 16),
          borderSide: const BorderSide(
            color: _CashierUi.inputSurfaceSoft,
            width: 1.1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(dense ? 14 : 16),
          borderSide: const BorderSide(color: Color(0xFFD4A04A), width: 1.2),
        ),
      ),
    );
  }
}

class _PaymentMethodChip extends StatelessWidget {
  const _PaymentMethodChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.icon,
    this.dense = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 8 : 10,
          vertical: dense ? 5 : 7,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? const Color(0x634D3515) : const Color(0xFF120A07),
          border: Border.all(
            color: selected ? const Color(0x88D4A04A) : const Color(0x1AF5EDE0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: dense ? 12 : 13,
              color: selected
                  ? const Color(0xFFF6D79A)
                  : const Color(0xC6F5EDE0),
            ),
            SizedBox(width: dense ? 4 : 5),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFFF6D79A)
                    : const Color(0xC6F5EDE0),
                fontSize: dense ? 10.6 : 11.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({
    required this.item,
    required this.onChanged,
    required this.onRemove,
  });

  final _CartItem item;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF120A07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0x16F5EDE0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.menuItem.name,
                  style: const TextStyle(
                    color: Color(0xFFF5EDE0),
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                if (item.notesController.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    item.notesController.text.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _CashierUi.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Row(
                  children: [
                    _CompactButton(
                      icon: Icons.remove,
                      onPressed: item.quantity > 1
                          ? () {
                              item.quantity -= 1;
                              onChanged();
                            }
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(
                          color: Color(0xFFF5EDE0),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _CompactButton(
                      icon: Icons.add,
                      onPressed: () {
                        item.quantity += 1;
                        onChanged();
                      },
                    ),
                    const Spacer(),
                    Text(
                      _peso(item.menuItem.price * item.quantity),
                      style: const TextStyle(
                        color: Color(0xFFF2DFC1),
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: onRemove,
                      child: const Icon(
                        Icons.close,
                        color: Color(0x80F2DFC1),
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactButton extends StatelessWidget {
  const _CompactButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.all(4),
        child: Icon(
          icon,
          color: onPressed != null
              ? const Color(0xFFF5EDE0)
              : const Color(0x40F5EDE0),
          size: 18,
        ),
      ),
    );
  }
}

class _QuickCustomizeDialog extends StatefulWidget {
  const _QuickCustomizeDialog({
    required this.item,
    required this.initialQuantity,
    required this.initialNotes,
  });

  final MenuPreviewItem item;
  final int initialQuantity;
  final String initialNotes;

  @override
  State<_QuickCustomizeDialog> createState() => _QuickCustomizeDialogState();
}

class _QuickCustomizeDialogState extends State<_QuickCustomizeDialog> {
  late int _quantity;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _quantity = widget.initialQuantity;
    _notesController = TextEditingController(text: widget.initialNotes);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF17100B),
      title: Text(
        widget.item.name,
        style: const TextStyle(color: _CashierUi.textPrimary),
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _peso(widget.item.price),
              style: const TextStyle(
                color: _CashierUi.accentSoft,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _CompactButton(
                  icon: Icons.remove,
                  onPressed: _quantity > 1
                      ? () => setState(() => _quantity -= 1)
                      : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '$_quantity',
                    style: const TextStyle(
                      color: _CashierUi.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _CompactButton(
                  icon: Icons.add,
                  onPressed: () => setState(() => _quantity += 1),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes / quick customization',
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              _QuickCustomizeResult(
                quantity: _quantity,
                notes: _notesController.text.trim(),
              ),
            );
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _QuickCustomizeResult {
  const _QuickCustomizeResult({required this.quantity, required this.notes});

  final int quantity;
  final String notes;
}

class _CartItem {
  _CartItem({required this.menuItem});

  final MenuPreviewItem menuItem;
  int quantity = 1;
  final TextEditingController notesController = TextEditingController();
}

AdminOrder? _findOrder(List<AdminOrder> orders, int orderId) {
  for (final order in orders) {
    if (order.id == orderId) {
      return order;
    }
  }

  return null;
}

String _message(Object error) {
  return error.toString().replaceFirst('Exception: ', '');
}

InputDecoration _cashierSoftInputDecoration({
  required String hintText,
  IconData? prefixIcon,
}) {
  return InputDecoration(
    hintText: hintText,
    labelText: hintText,
    hintStyle: const TextStyle(
      color: _CashierUi.inputHint,
      fontSize: 12.4,
      fontWeight: FontWeight.w500,
    ),
    labelStyle: const TextStyle(
      color: _CashierUi.inputHint,
      fontSize: 12.2,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: prefixIcon == null
        ? null
        : Icon(prefixIcon, size: 17, color: _CashierUi.inputHint),
    isDense: true,
    filled: true,
    fillColor: _CashierUi.inputSurface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(
        color: _CashierUi.inputSurfaceSoft,
        width: 1.1,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: _CashierUi.accent, width: 1.3),
    ),
  );
}
