import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/admin_category.dart';
import '../../models/admin_archive.dart';
import '../../models/admin_dashboard.dart';
import '../../models/admin_menu_item.dart';
import '../../models/admin_order.dart';
import '../../models/admin_report.dart';
import '../../models/admin_setting.dart';
import '../../models/admin_staff_user.dart';
import '../../models/auth_user.dart';
import '../../models/our_story_content.dart';
import '../../models/role_info.dart';
import '../../services/admin_report_printer.dart';
import '../../services/api_service.dart';
import '../../state/auth_controller.dart';
import '../../theme/app_theme.dart';
import 'admin_dashboard_providers.dart';
import '../home_screen.dart';
import '../login_screen.dart';

enum AdminSection {
  dashboard('Dashboard'),
  categories('Category Management'),
  menu('Menu Management'),
  orders('Order Management'),
  archive('Archive'),
  kiosk('Kiosk Order Monitoring'),
  users('Users Management'),
  reports('Reports'),
  settings('Settings');

  const AdminSection(this.label);

  final String label;
}

class _AdminCoffeePalette {
  static const Color page = Color(0xFF21130F);
  static const Color pageSoft = Color(0xFF2A1812);
  static const Color sidebarTop = Color(0xFF38221B);
  static const Color sidebarBottom = Color(0xFF261510);
  static const Color topbar = Color(0xFF251611);
  static const Color panelTop = Color(0xFF35211A);
  static const Color panelBottom = Color(0xFF291813);
  static const Color panelAlt = Color(0xFF2F1B15);
  static const Color card = Color(0xFF301D17);
  static const Color cardDeep = Color(0xFF271712);
  static const Color border = Color(0x2BC9B29C);
  static const Color borderStrong = Color(0x52C38F60);
  static const Color text = Color(0xFFF7EBDD);
  static const Color textSoft = Color(0xE6EBD8C4);
  static const Color textMuted = Color(0xBFCFB39A);
  static const Color accent = Color(0xFFD9A46A);
  static const Color accentSoft = Color(0x2ED9A46A);
  static const Color cream = Color(0xFFF1D2AF);
  static const Color mocha = Color(0xFF8A5A3C);
  static const Color cinnamon = Color(0xFFD07A54);
  static const Color sage = Color(0xFF8EAD84);
  static const Color walnut = Color(0xFFA07152);
  static const Color berry = Color(0xFFE18274);
}

IconData _adminSectionIcon(AdminSection section) {
  return switch (section) {
    AdminSection.dashboard => Icons.dashboard_outlined,
    AdminSection.categories => Icons.category_outlined,
    AdminSection.menu => Icons.restaurant_menu_outlined,
    AdminSection.orders => Icons.receipt_long_outlined,
    AdminSection.archive => Icons.archive_outlined,
    AdminSection.kiosk => Icons.point_of_sale_outlined,
    AdminSection.users => Icons.groups_2_outlined,
    AdminSection.reports => Icons.assessment_outlined,
    AdminSection.settings => Icons.settings_outlined,
  };
}

String _adminSectionNavLabel(AdminSection section) {
  return switch (section) {
    AdminSection.dashboard => 'Dashboard',
    AdminSection.categories => 'Categories',
    AdminSection.menu => 'Menu',
    AdminSection.orders => 'Orders',
    AdminSection.archive => 'Archive',
    AdminSection.kiosk => 'Kiosk',
    AdminSection.users => 'Users',
    AdminSection.reports => 'Reports',
    AdminSection.settings => 'Settings',
  };
}

const List<AdminSection> _adminSidebarSections = [
  AdminSection.dashboard,
  AdminSection.menu,
  AdminSection.orders,
  AdminSection.archive,
  AdminSection.users,
  AdminSection.reports,
  AdminSection.settings,
];

class AdminShellScreen extends StatefulWidget {
  const AdminShellScreen({
    super.key,
    required this.authController,
    this.initialSection = AdminSection.dashboard,
  });

  static const routeName = '/admin';

  final AuthController authController;
  final AdminSection initialSection;

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  late AdminSection _currentSection;

  @override
  void initState() {
    super.initState();
    _currentSection = _normalizeSection(widget.initialSection);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _redirectIfKioskSectionIsBlocked();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1024;
    final isTablet = width >= 768 && width < 1024;
    final sidebarWidth = isDesktop ? 260.0 : (isTablet ? 88.0 : 260.0);

    return _AdminRouteGuard(
      authController: widget.authController,
      child: Scaffold(
        backgroundColor: _AdminCoffeePalette.page,
        drawer: !isDesktop
            ? Drawer(
                backgroundColor: _AdminCoffeePalette.pageSoft,
                child: _AdminSidebar(
                  currentSection: _currentSection,
                  user: widget.authController.user,
                  onSelect: _handleSectionSelected,
                ),
              )
            : null,
        body: SafeArea(
          child: Row(
            children: [
              if (isDesktop || isTablet)
                SizedBox(
                  width: sidebarWidth,
                  child: _AdminSidebar(
                    currentSection: _currentSection,
                    user: widget.authController.user,
                    onSelect: _handleSectionSelected,
                    compact: isTablet && !isDesktop,
                  ),
                ),
              Expanded(
                child: Column(
                  children: [
                    _AdminTopbar(
                      authController: widget.authController,
                      section: _currentSection,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          isDesktop ? 16 : 16,
                          isDesktop ? 6 : 10,
                          isDesktop ? 16 : 16,
                          isDesktop ? 18 : 24,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isDesktop ? 1360 : double.infinity,
                            ),
                            child: _buildSectionContent(),
                          ),
                        ),
                      ),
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

  void _handleSectionSelected(AdminSection section) {
    final isMobileDrawer = MediaQuery.of(context).size.width < 1024;
    final navigator = Navigator.of(context);

    if (isMobileDrawer && navigator.canPop()) {
      navigator.pop();
    }

    setState(() {
      _currentSection = _normalizeSection(section);
    });
  }

  AdminSection _normalizeSection(AdminSection section) {
    return section == AdminSection.kiosk ? AdminSection.dashboard : section;
  }

  void _redirectIfKioskSectionIsBlocked() {
    if (_currentSection != AdminSection.kiosk) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      setState(() {
        _currentSection = AdminSection.dashboard;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kiosk is coming soon.')));
    });
  }

  Widget _buildSectionContent() {
    switch (_currentSection) {
      case AdminSection.dashboard:
        return _AdminDashboardWorkspace(
          authController: widget.authController,
          onNavigateToSection: _handleSectionSelected,
        );
      case AdminSection.categories:
        return _MenuManagementScreen(authController: widget.authController);
      case AdminSection.menu:
        return _MenuManagementScreen(authController: widget.authController);
      case AdminSection.orders:
        return _OrderManagementScreen(authController: widget.authController);
      case AdminSection.archive:
        return _ArchiveManagementScreen(authController: widget.authController);
      case AdminSection.kiosk:
        return const _AdminComingSoonPanel(
          title: 'Kiosk coming soon',
          message:
              'The Kiosk module is temporarily hidden until implementation is ready.',
        );
      case AdminSection.users:
        return _StaffUserManagementScreen(
          authController: widget.authController,
        );
      case AdminSection.reports:
        return _ReportsScreen(authController: widget.authController);
      case AdminSection.settings:
        return _SettingsScreen(authController: widget.authController);
    }
  }
}

class _AdminComingSoonPanel extends StatelessWidget {
  const _AdminComingSoonPanel({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _AdminCoffeePalette.panelTop,
            _AdminCoffeePalette.panelBottom,
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _AdminCoffeePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.construction_outlined,
            color: _AdminCoffeePalette.accent,
            size: 28,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: _AdminCoffeePalette.text,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              color: _AdminCoffeePalette.textMuted,
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminRouteGuard extends StatelessWidget {
  const _AdminRouteGuard({required this.authController, required this.child});

  final AuthController authController;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final user = authController.user;

    if (!authController.isAuthenticated || user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        }
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!authController.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Admin access is required for this area.'),
            ),
          );
          Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
        }
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return child;
  }
}

class _AdminSidebar extends StatelessWidget {
  const _AdminSidebar({
    required this.currentSection,
    required this.onSelect,
    this.user,
    this.compact = false,
  });

  final AdminSection currentSection;
  final ValueChanged<AdminSection> onSelect;
  final AuthUser? user;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _AdminCoffeePalette.sidebarTop,
            _AdminCoffeePalette.sidebarBottom,
          ],
        ),
        border: Border(right: BorderSide(color: _AdminCoffeePalette.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              compact ? 10 : 12,
              14,
              compact ? 10 : 12,
              12,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 34,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.fromLTRB(
                        compact ? 10 : 16,
                        16,
                        compact ? 10 : 16,
                        16,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0x443A241C), Color(0x22271510)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: _AdminCoffeePalette.border),
                      ),
                      child: compact
                          ? Column(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: _AdminCoffeePalette.accentSoft,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _AdminCoffeePalette.borderStrong,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.local_cafe_outlined,
                                    color: _AdminCoffeePalette.accent,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'ADMIN',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _AdminCoffeePalette.textMuted,
                                    letterSpacing: 1.4,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: _AdminCoffeePalette.accentSoft,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _AdminCoffeePalette.borderStrong,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.local_cafe_outlined,
                                    color: _AdminCoffeePalette.accent,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      RichText(
                                        text: const TextSpan(
                                          style: TextStyle(
                                            color: _AdminCoffeePalette.text,
                                            fontSize: 18,
                                            height: 0.95,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          children: [
                                            TextSpan(text: 'Valco '),
                                            TextSpan(
                                              text: 'Cafe',
                                              style: TextStyle(
                                                color:
                                                    _AdminCoffeePalette.accent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'ADMIN MODULE',
                                        style: TextStyle(
                                          color: _AdminCoffeePalette.textMuted,
                                          letterSpacing: 1.5,
                                          fontSize: 9.8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),
                    ..._adminSidebarSections.map(
                      (section) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _SidebarItem(
                          icon: _adminSectionIcon(section),
                          label: _adminSectionNavLabel(section),
                          selected: currentSection == section,
                          compact: compact,
                          enabled:
                              section == AdminSection.dashboard ||
                              section == AdminSection.menu ||
                              section == AdminSection.orders ||
                              section == AdminSection.archive ||
                              section == AdminSection.kiosk ||
                              section == AdminSection.users ||
                              section == AdminSection.reports ||
                              section == AdminSection.settings,
                          onTap: () => onSelect(section),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (user != null)
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 8 : 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x18140D0A),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _AdminCoffeePalette.border),
                        ),
                        child: compact
                            ? Column(
                                children: [
                                  _SidebarAvatar(user: user!),
                                  const SizedBox(height: 8),
                                  const Icon(
                                    Icons.shield_outlined,
                                    size: 14,
                                    color: _AdminCoffeePalette.accent,
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  _SidebarAvatar(user: user!),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          user!.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: _AdminCoffeePalette.text,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          user!.roleLabel.toUpperCase(),
                                          style: const TextStyle(
                                            color:
                                                _AdminCoffeePalette.textMuted,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ],
                                    ),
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

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0x4AD9A46A), Color(0x22A07152)],
                )
              : null,
          color: selected ? null : const Color(0x221B100C),
          border: Border.all(
            color: selected
                ? _AdminCoffeePalette.borderStrong
                : _AdminCoffeePalette.border,
          ),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x30A56B43),
                    blurRadius: 14,
                    offset: Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: compact
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0x26FFF0E0)
                    : const Color(0x221C120E),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected
                      ? const Color(0x34FFF0E0)
                      : _AdminCoffeePalette.border,
                ),
              ),
              child: Icon(
                icon,
                size: 14,
                color: selected
                    ? _AdminCoffeePalette.text
                    : _AdminCoffeePalette.accent,
              ),
            ),
            if (!compact) ...[
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: enabled
                        ? _AdminCoffeePalette.text
                        : _AdminCoffeePalette.textMuted,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              if (!enabled)
                const Text(
                  'Soon',
                  style: TextStyle(
                    color: _AdminCoffeePalette.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SidebarAvatar extends StatelessWidget {
  const _SidebarAvatar({required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _AdminCoffeePalette.accentSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _AdminCoffeePalette.borderStrong),
      ),
      child: Text(
        initials.isEmpty ? 'A' : initials,
        style: const TextStyle(
          color: _AdminCoffeePalette.text,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _AdminTopbar extends StatelessWidget {
  const _AdminTopbar({required this.authController, required this.section});

  final AuthController authController;
  final AdminSection section;

  @override
  Widget build(BuildContext context) {
    final user = authController.user!;
    final isMobile = MediaQuery.of(context).size.width < 980;
    final isNarrowMobile = MediaQuery.of(context).size.width < 560;
    final todayLabel = _formatAdminDate(DateTime.now());
    final isDashboard = section == AdminSection.dashboard;

    return Container(
      padding: EdgeInsets.fromLTRB(
        isNarrowMobile ? 12 : 18,
        isNarrowMobile ? 10 : 14,
        isNarrowMobile ? 12 : 18,
        isNarrowMobile ? 8 : 10,
      ),
      decoration: const BoxDecoration(
        color: _AdminCoffeePalette.topbar,
        border: Border(bottom: BorderSide(color: _AdminCoffeePalette.border)),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Builder(
                      builder: (context) => Container(
                        decoration: BoxDecoration(
                          color: const Color(0x331D120E),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _AdminCoffeePalette.border),
                        ),
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Scaffold.of(context).openDrawer(),
                          icon: const Icon(
                            Icons.menu_rounded,
                            color: _AdminCoffeePalette.text,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _adminSectionNavLabel(section),
                            style: TextStyle(
                              color: _AdminCoffeePalette.text,
                              fontSize: isNarrowMobile ? 20 : 21,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isDashboard
                                ? 'Welcome back, Valco Admin. Here\'s what\'s happening today.'
                                : section == AdminSection.users
                                ? 'Manage staff and customer account status.'
                                : 'Clean, practical tools for daily cafe operations.',
                            style: TextStyle(
                              color: _AdminCoffeePalette.textMuted,
                              fontSize: isNarrowMobile ? 12.5 : 13,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isNarrowMobile ? 10 : 12),
                Wrap(
                  runSpacing: isNarrowMobile ? 8 : 12,
                  spacing: isNarrowMobile ? 8 : 12,
                  children: [
                    _AdminToolbarButton(
                      icon: Icons.calendar_today_outlined,
                      label: todayLabel,
                    ),
                    _AdminIdentityChip(user: user),
                    _AdminLogoutButton(authController: authController),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _adminSectionNavLabel(section),
                        style: const TextStyle(
                          color: _AdminCoffeePalette.text,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isDashboard
                            ? 'Welcome back, Valco Admin. Here\'s what\'s happening today.'
                            : section == AdminSection.users
                            ? 'Manage staff and customer account status.'
                            : 'Clean, practical tools for daily cafe operations.',
                        style: TextStyle(
                          color: _AdminCoffeePalette.textMuted,
                          height: 1.45,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                _AdminToolbarButton(
                  icon: Icons.calendar_today_outlined,
                  label: todayLabel,
                ),
                const SizedBox(width: 10),
                _AdminIdentityChip(user: user),
                const SizedBox(width: 12),
                _AdminLogoutButton(authController: authController),
              ],
            ),
    );
  }
}

class _AdminToolbarButton extends StatelessWidget {
  const _AdminToolbarButton({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _AdminCoffeePalette.cardDeep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _AdminCoffeePalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: _AdminCoffeePalette.cream),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: _AdminCoffeePalette.text,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminIdentityChip extends StatelessWidget {
  const _AdminIdentityChip({required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final isNarrowMobile = MediaQuery.of(context).size.width < 560;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrowMobile ? 10 : 14,
        vertical: isNarrowMobile ? 8 : 10,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x2A3B241C), Color(0x1C241510)],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _AdminCoffeePalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: isNarrowMobile ? 30 : 34,
            height: isNarrowMobile ? 30 : 34,
            decoration: BoxDecoration(
              color: _AdminCoffeePalette.accentSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _AdminCoffeePalette.borderStrong),
            ),
            child: Icon(
              Icons.admin_panel_settings_outlined,
              size: isNarrowMobile ? 16 : 18,
              color: _AdminCoffeePalette.accent,
            ),
          ),
          SizedBox(width: isNarrowMobile ? 8 : 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                user.name,
                style: TextStyle(
                  color: _AdminCoffeePalette.text,
                  fontSize: isNarrowMobile ? 12.5 : 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                user.roleLabel.toUpperCase(),
                style: TextStyle(
                  color: _AdminCoffeePalette.accent,
                  fontSize: isNarrowMobile ? 10 : 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminLogoutButton extends StatelessWidget {
  const _AdminLogoutButton({required this.authController});

  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    final isNarrowMobile = MediaQuery.of(context).size.width < 560;

    return OutlinedButton.icon(
      onPressed: authController.isBusy
          ? null
          : () async {
              await authController.logout();
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  LoginScreen.routeName,
                  (route) => false,
                );
              }
            },
      style: isNarrowMobile
          ? OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              visualDensity: VisualDensity.compact,
            )
          : null,
      icon: Icon(Icons.logout_rounded, size: isNarrowMobile ? 16 : 18),
      label: Text(
        'Logout',
        style: TextStyle(fontSize: isNarrowMobile ? 12.5 : null),
      ),
    );
  }
}

class _DashboardScreen extends ConsumerStatefulWidget {
  const _DashboardScreen({
    required this.authController,
    required this.onNavigateToSection,
  });

  final AuthController authController;
  final ValueChanged<AdminSection> onNavigateToSection;

  @override
  ConsumerState<_DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<_DashboardScreen> {
  late Future<AdminDashboard> _dashboardFuture;
  late DateTime _selectedDate;
  String _selectedPeriod = 'day';
  String _recentOrdersFilter = 'today';
  bool _autoRefreshEnabled = false;
  Timer? _autoRefreshTimer;
  int _recentOrdersLimit = 10;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _dashboardFuture = _fetchDashboard();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  AdminDashboardRequest? _buildDashboardRequest() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return null;
    }

    return AdminDashboardRequest(
      apiService: widget.authController.apiService,
      token: token,
      selectedDate: _selectedDate,
      period: _selectedPeriod,
      orderFilter: _recentOrdersFilter,
      orderLimit: _recentOrdersLimit,
      orderOffset: 0,
    );
  }

  Future<AdminDashboard> _fetchDashboard() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    return widget.authController.apiService.fetchAdminDashboard(
      token,
      date: _dateOnly(_selectedDate),
      period: _selectedPeriod,
    );
  }

  Future<void> _reload() async {
    final request = _buildDashboardRequest();
    if (request == null) return;
    ref.invalidate(dashboardBundleProvider(request));
    ref.invalidate(kpiProvider(request));
    ref.invalidate(alertsProvider(request));
    ref.invalidate(salesProvider(request));
    ref.invalidate(activityProvider(request));
    ref.invalidate(ordersProvider(request));
  }

  Future<void> _openOrder(AdminOrder order) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => _OrderDetailsDialog(
        authController: widget.authController,
        orderId: order.id,
        title: 'Order Details',
        useKioskEndpoints: false,
      ),
    );

    if (changed == true) {
      await _reload();
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );

    if (picked == null) return;

    setState(() {
      _selectedDate = picked;
      _recentOrdersLimit = 10;
    });
  }

  void _setAutoRefresh(bool enabled, {int seconds = 60}) {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;

    if (enabled) {
      _autoRefreshTimer = Timer.periodic(Duration(seconds: seconds), (_) {
        if (!mounted) return;
        _reload();
      });
    }

    setState(() {
      _autoRefreshEnabled = enabled;
    });
  }

  Future<void> _exportDashboardReport(AdminDashboard dashboard) async {
    final buffer = StringBuffer()
      ..writeln('Metric,Value')
      ..writeln('Selected Date,${_dateOnly(_selectedDate)}')
      ..writeln('Period,${_selectedPeriod.toUpperCase()}')
      ..writeln('Total Sales,${dashboard.summary.totalSalesToday}')
      ..writeln('Orders Today,${dashboard.summary.totalOrdersToday}')
      ..writeln('Completed Orders,${dashboard.summary.completedOrdersCount}')
      ..writeln('Pending Orders,${dashboard.summary.pendingOrdersCount}')
      ..writeln(
        'Average Order Value,${dashboard.summary.averageOrderValueToday}',
      )
      ..writeln()
      ..writeln('Recent Orders')
      ..writeln('Order ID,Customer,Type,Total,Status,Time');

    for (final order in _filteredRecentOrders(dashboard.recentOrders)) {
      buffer.writeln(
        [
          order.orderNumber,
          order.displayCustomerName,
          _formatEnumLabel(order.fulfillmentType ?? order.orderType),
          order.total.toStringAsFixed(2),
          order.status,
          _formatDateTime(order.orderedAt),
        ].join(','),
      );
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dashboard report copied as CSV data.')),
    );
  }

  List<AdminOrder> _filteredRecentOrders(List<AdminOrder> orders) {
    final selectedLocalDate = _selectedDate.toLocal();
    return orders
        .where((order) {
          final orderedAt = order.orderedAt?.toLocal();
          if (orderedAt == null) return false;

          switch (_recentOrdersFilter) {
            case 'week':
              final weekStart = _selectedDate.toLocal().subtract(
                Duration(days: _selectedDate.weekday - 1),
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
              return orderedAt.year == _selectedDate.year &&
                  orderedAt.month == _selectedDate.month &&
                  orderedAt.day == _selectedDate.day;
            case 'today':
            default:
              return orderedAt.year == selectedLocalDate.year &&
                  orderedAt.month == selectedLocalDate.month &&
                  orderedAt.day == selectedLocalDate.day;
          }
        })
        .toList(growable: false);
  }

  String _periodLabel(String value) => switch (value) {
    'week' => 'Week',
    'month' => 'Month',
    _ => 'Today',
  };

  String _formatLastUpdated(DateTime? value) {
    if (value == null) return 'Last updated just now';
    return 'Last updated ${_formatDateTime(value.toLocal())}';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isNarrowMobile = width < 560;

    return FutureBuilder<AdminDashboard>(
      future: _dashboardFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _AdminPanelCard(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return _AdminPanelCard(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dashboard data could not be loaded.',
                    style: TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    style: const TextStyle(
                      color: Color(0xB3F5EDE0),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final dashboard = snapshot.data!;
        final pendingOrders = dashboard.pendingOrdersCount;
        final user = widget.authController.user;
        final recentOrders = _filteredRecentOrders(dashboard.recentOrders);
        final analyticsReady = dashboard.analytics.ready;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 14,
              runSpacing: 14,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: width < 1100 ? double.infinity : 520,
                  child: const Text(
                    'Monitor live cafe performance, react to operational risk, and drill into today’s order flow from one control surface.',
                    style: TextStyle(color: Color(0xB3F5EDE0), height: 1.7),
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(_dateOnly(_selectedDate)),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _exportDashboardReport(dashboard),
                      icon: const Icon(Icons.file_download_outlined, size: 18),
                      label: const Text('Export Report'),
                    ),
                    _DashboardMetaChip(
                      icon: Icons.update_outlined,
                      label: _formatLastUpdated(dashboard.meta.lastUpdatedAt),
                    ),
                    _DashboardAutoRefreshToggle(
                      value: _autoRefreshEnabled,
                      onChanged: (value) => _setAutoRefresh(
                        value,
                        seconds: dashboard.meta.autoRefreshSeconds,
                      ),
                    ),
                    _DashboardNotificationBell(
                      count: dashboard.summary.alertCount,
                    ),
                    if (user != null) _AdminIdentityChip(user: user),
                    _AdminLogoutButton(authController: widget.authController),
                  ],
                ),
              ],
            ),
            SizedBox(height: isNarrowMobile ? 18 : 22),
            _DashboardSectionCard(
              title: 'KPI Summary',
              subtitle:
                  'A clean read on revenue, order volume, queue pressure, and average ticket size.',
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final spacing = isNarrowMobile ? 10.0 : 14.0;
                  final cardWidth = constraints.maxWidth >= 1400
                      ? (constraints.maxWidth - (spacing * 4)) / 5
                      : constraints.maxWidth >= 900
                      ? (constraints.maxWidth - spacing) / 2
                      : constraints.maxWidth;
                  final kpis = [
                    _DashboardKpiData(
                      label: 'Total Sales',
                      value: _currency(dashboard.summary.totalSalesToday),
                      icon: Icons.account_balance_wallet_outlined,
                      tone: _AdminCoffeePalette.accent,
                      deltaText:
                          '${dashboard.summary.salesComparisonPercentage >= 0 ? 'Up' : 'Down'} ${dashboard.summary.salesComparisonPercentage.abs().toStringAsFixed(1)}% vs previous period',
                      deltaColor:
                          dashboard.summary.salesComparisonPercentage >= 0
                          ? _AdminCoffeePalette.sage
                          : _AdminCoffeePalette.berry,
                      targetSection: AdminSection.reports,
                    ),
                    _DashboardKpiData(
                      label: 'Orders Today',
                      value: dashboard.summary.totalOrdersToday.toString(),
                      icon: Icons.receipt_long_outlined,
                      tone: _AdminCoffeePalette.sage,
                      deltaText:
                          'Dine-in ${dashboard.summary.dineInOrdersCount} • Takeout ${dashboard.summary.takeoutOrdersCount} • Delivery ${dashboard.summary.deliveryOrdersCount}',
                      deltaColor: _AdminCoffeePalette.sage,
                      targetSection: AdminSection.orders,
                    ),
                    _DashboardKpiData(
                      label: 'Completed Orders',
                      value: dashboard.summary.completedOrdersCount.toString(),
                      icon: Icons.check_circle_outline_rounded,
                      tone: _AdminCoffeePalette.mocha,
                      deltaText:
                          'Closed successfully this ${_periodLabel(_selectedPeriod).toLowerCase()}',
                      deltaColor: _AdminCoffeePalette.cream,
                      targetSection: AdminSection.orders,
                    ),
                    _DashboardKpiData(
                      label: 'Pending Orders',
                      value: pendingOrders.toString(),
                      icon: Icons.pending_actions_outlined,
                      tone: pendingOrders > 0
                          ? _AdminCoffeePalette.cinnamon
                          : _AdminCoffeePalette.sage,
                      deltaText: pendingOrders > 0
                          ? 'Needs cashier or barista attention'
                          : 'Queue is clear',
                      deltaColor: pendingOrders > 0
                          ? _AdminCoffeePalette.cinnamon
                          : _AdminCoffeePalette.sage,
                      targetSection: AdminSection.orders,
                    ),
                    _DashboardKpiData(
                      label: 'Average Order Value',
                      value: _currency(
                        dashboard.summary.averageOrderValueToday,
                      ),
                      icon: Icons.local_offer_outlined,
                      tone: _AdminCoffeePalette.walnut,
                      deltaText:
                          'Previous total ${_currency(dashboard.summary.previousPeriodSalesTotal)}',
                      deltaColor: _AdminCoffeePalette.cream,
                      targetSection: AdminSection.reports,
                    ),
                  ];

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final item in kpis)
                        SizedBox(
                          width: cardWidth,
                          child: _DashboardKpiCard(
                            data: item,
                            onTap: () =>
                                widget.onNavigateToSection(item.targetSection),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: isNarrowMobile ? 18 : 22),
            _DashboardSectionCard(
              title: 'Alerts',
              subtitle:
                  'Warnings, queue health, and operational changes surfaced without extra visual weight.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (dashboard.alerts.isEmpty)
                    const _DashboardEmptyMessage(
                      message:
                          'No active alerts right now. The cafe is operating within expected ranges.',
                    )
                  else
                    Column(
                      children: [
                        for (
                          var index = 0;
                          index < dashboard.alerts.length;
                          index++
                        ) ...[
                          if (index > 0)
                            const Divider(
                              height: 1,
                              color: _AdminCoffeePalette.border,
                            ),
                          _DashboardAlertBadge(alert: dashboard.alerts[index]),
                        ],
                      ],
                    ),
                  const SizedBox(height: 16),
                  _SystemHealthPanel(health: dashboard.systemHealth),
                ],
              ),
            ),
            SizedBox(height: isNarrowMobile ? 18 : 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 1080;
                final salesOverview = _DashboardSectionCard(
                  title: 'Sales Overview',
                  subtitle:
                      'Current ${_periodLabel(_selectedPeriod).toLowerCase()} sales versus the previous period.',
                  trailing: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in const ['day', 'week', 'month'])
                        _DashboardTrendChip(
                          label: _periodLabel(option),
                          selected: _selectedPeriod == option,
                          onTap: () {
                            setState(() {
                              _selectedPeriod = option;
                              _dashboardFuture = _fetchDashboard();
                            });
                          },
                        ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 250,
                        child: _SalesTrendChart(points: dashboard.salesTrend),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _DashboardPill(
                            label:
                                'Peak hour: ${dashboard.insights.peakHourLabel.isEmpty ? 'N/A' : dashboard.insights.peakHourLabel}',
                          ),
                          _DashboardPill(
                            label:
                                'Previous sales: ${_currency(dashboard.summary.previousPeriodSalesTotal)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                );

                final paymentBreakdown = _DashboardSectionCard(
                  title: 'Payment Breakdown',
                  subtitle:
                      'Payment method split with actual values and share of paid sales.',
                  child: _PaymentMethodPanel(
                    items: dashboard.paymentMethodSummary,
                    totalSales: dashboard.summary.totalSalesToday,
                    note: dashboard.paymentBreakdownNote,
                  ),
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: salesOverview),
                      const SizedBox(width: 20),
                      Expanded(flex: 4, child: paymentBreakdown),
                    ],
                  );
                }

                return Column(
                  children: [
                    salesOverview,
                    SizedBox(height: isNarrowMobile ? 16 : 20),
                    paymentBreakdown,
                  ],
                );
              },
            ),
            SizedBox(height: isNarrowMobile ? 18 : 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 1080;
                final productsPanel = _DashboardSectionCard(
                  title: 'Top Products',
                  subtitle:
                      'Best and weakest performers for the selected reporting period.',
                  trailing: _DashboardViewAllLink(
                    label: 'Open Menu',
                    onTap: () => widget.onNavigateToSection(AdminSection.menu),
                  ),
                  child: _TopProductsPanel(
                    topItems: dashboard.topSellingItems,
                    lowItems: dashboard.lowPerformingItems,
                    onPromote: () =>
                        widget.onNavigateToSection(AdminSection.menu),
                  ),
                );

                final insightsPanel = _DashboardSectionCard(
                  title: 'Operational Insights',
                  subtitle:
                      'Demand signals, service speed, revenue pacing, and live activity in one workspace.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _OperationalInsightsPanel(
                        dashboard: dashboard,
                        analyticsReady: analyticsReady,
                        analyticsMessage: dashboard.analytics.message,
                      ),
                      const SizedBox(height: 18),
                      const Divider(
                        height: 1,
                        color: _AdminCoffeePalette.border,
                      ),
                      const SizedBox(height: 18),
                      _PerformanceMetricsPanel(
                        performance: dashboard.performance,
                        analyticsReady: analyticsReady,
                        analyticsMessage: dashboard.analytics.message,
                      ),
                      const SizedBox(height: 18),
                      const Divider(
                        height: 1,
                        color: _AdminCoffeePalette.border,
                      ),
                      const SizedBox(height: 18),
                      LayoutBuilder(
                        builder: (context, innerConstraints) {
                          final stack = innerConstraints.maxWidth < 760;

                          final revenue = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Revenue Goal',
                                style: TextStyle(
                                  color: _AdminCoffeePalette.text,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _RevenueGoalPanel(goal: dashboard.revenueGoal),
                            ],
                          );

                          final activity = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Live Activity',
                                style: TextStyle(
                                  color: _AdminCoffeePalette.text,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _ActivityFeedPanel(items: dashboard.activityFeed),
                            ],
                          );

                          if (stack) {
                            return Column(
                              children: [
                                revenue,
                                const SizedBox(height: 18),
                                const Divider(
                                  height: 1,
                                  color: _AdminCoffeePalette.border,
                                ),
                                const SizedBox(height: 18),
                                activity,
                              ],
                            );
                          }

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: revenue),
                              const SizedBox(width: 20),
                              Expanded(child: activity),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: productsPanel),
                      const SizedBox(width: 20),
                      Expanded(flex: 6, child: insightsPanel),
                    ],
                  );
                }

                return Column(
                  children: [
                    productsPanel,
                    SizedBox(height: isNarrowMobile ? 16 : 20),
                    insightsPanel,
                  ],
                );
              },
            ),
            SizedBox(height: isNarrowMobile ? 18 : 22),
            _DashboardSectionCard(
              title: 'Recent Orders',
              subtitle:
                  'Open an order directly from the dashboard and scan live status movement.',
              trailing: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in const {
                    'today': 'Today',
                    'week': 'This Week',
                    'custom': 'Custom',
                  }.entries)
                    _DashboardTrendChip(
                      label: option.value,
                      selected: _recentOrdersFilter == option.key,
                      onTap: () {
                        setState(() {
                          _recentOrdersFilter = option.key;
                        });
                      },
                    ),
                  _DashboardViewAllLink(
                    label: 'View All',
                    onTap: () =>
                        widget.onNavigateToSection(AdminSection.orders),
                  ),
                ],
              ),
              onTap: () => widget.onNavigateToSection(AdminSection.orders),
              child: recentOrders.isEmpty
                  ? const _DashboardEmptyMessage(
                      message:
                          'Transactions for the selected order filter will appear here.',
                    )
                  : Column(
                      children: [
                        const _RecentOrdersTableHeader(),
                        for (final order in recentOrders.take(8))
                          _DashboardRecentOrderRow(
                            order: order,
                            onViewDetails: () => _openOrder(order),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _AdminDashboardWorkspace extends ConsumerStatefulWidget {
  const _AdminDashboardWorkspace({
    required this.authController,
    required this.onNavigateToSection,
  });

  final AuthController authController;
  final ValueChanged<AdminSection> onNavigateToSection;

  @override
  ConsumerState<_AdminDashboardWorkspace> createState() =>
      _AdminDashboardWorkspaceState();
}

class _AdminDashboardWorkspaceState
    extends ConsumerState<_AdminDashboardWorkspace> {
  late DateTime _selectedDate;
  String _selectedPeriod = 'day';
  String _recentOrdersFilter = 'today';
  int _recentOrdersLimit = 10;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  @override
  void dispose() {
    super.dispose();
  }

  AdminDashboardRequest? _request() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) return null;

    return AdminDashboardRequest(
      apiService: widget.authController.apiService,
      token: token,
      selectedDate: _selectedDate,
      period: _selectedPeriod,
      orderFilter: _recentOrdersFilter,
      orderLimit: _recentOrdersLimit,
      orderOffset: 0,
    );
  }

  Future<void> _reload() async {
    final request = _request();
    if (request == null) return;
    ref.invalidate(dashboardBundleProvider(request));
    ref.invalidate(kpiProvider(request));
    ref.invalidate(alertsProvider(request));
    ref.invalidate(salesProvider(request));
    ref.invalidate(activityProvider(request));
    ref.invalidate(ordersProvider(request));
  }

  Future<void> _openOrder(AdminOrder order) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => _OrderDetailsDialog(
        authController: widget.authController,
        orderId: order.id,
        title: 'Order Details',
        useKioskEndpoints: false,
      ),
    );

    if (changed == true) {
      await _reload();
    }
  }

  String _periodLabel(String value) => switch (value) {
    'week' => 'Week',
    'month' => 'Month',
    _ => 'Today',
  };

  List<AdminOrder> _recentOrdersForCurrentFilter(List<AdminOrder> orders) {
    final selectedLocalDate = _selectedDate.toLocal();
    return orders
        .where((order) {
          final orderedAt = order.orderedAt?.toLocal();
          if (orderedAt == null) return false;

          switch (_recentOrdersFilter) {
            case 'week':
              final weekStart = selectedLocalDate.subtract(
                Duration(days: selectedLocalDate.weekday - 1),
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
            case 'today':
            default:
              return orderedAt.year == selectedLocalDate.year &&
                  orderedAt.month == selectedLocalDate.month &&
                  orderedAt.day == selectedLocalDate.day;
          }
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final request = _request();
    final width = MediaQuery.of(context).size.width;
    final isNarrowMobile = width < 560;

    if (request == null) {
      return _DashboardErrorCard(
        message: 'Admin session is not available.',
        onRetry: _reload,
      );
    }

    final dashboardAsync = ref.watch(dashboardBundleProvider(request));
    final kpiAsync = ref.watch(kpiProvider(request));
    final salesAsync = ref.watch(salesProvider(request));
    final ordersAsync = ref.watch(ordersProvider(request));
    final dashboard = dashboardAsync.asData?.value;
    if (dashboardAsync.isLoading && dashboard == null) {
      return const _DashboardLoadingView();
    }

    if (dashboardAsync.hasError && dashboard == null) {
      return _DashboardErrorCard(
        message: dashboardAsync.error.toString().replaceFirst(
          'Exception: ',
          '',
        ),
        onRetry: _reload,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: isNarrowMobile ? 18 : 22),
        _DashboardSectionCard(
          title: 'KPI Summary',
          subtitle:
              'A clean read on revenue, order volume, queue pressure, and average ticket size.',
          child: kpiAsync.when(
            loading: () => const _DashboardSectionSkeleton(),
            error: (error, _) => _SectionInlineError(
              message: error.toString().replaceFirst('Exception: ', ''),
              onRetry: _reload,
            ),
            data: (summary) => _DashboardKpiGrid(
              summary: summary,
              statusSummary: dashboard?.statusSummary ?? const [],
              onNavigateToSection: widget.onNavigateToSection,
            ),
          ),
        ),
        SizedBox(height: isNarrowMobile ? 18 : 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1080;
            final salesOverview = _DashboardSectionCard(
              title: 'Sales Overview',
              subtitle: 'Current sales vs the previous period.',
              trailing: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in const ['day', 'week', 'month'])
                    _DashboardTrendChip(
                      label: _periodLabel(option),
                      selected: _selectedPeriod == option,
                      onTap: () {
                        setState(() {
                          _selectedPeriod = option;
                        });
                      },
                    ),
                ],
              ),
              child: salesAsync.when(
                loading: () => const _DashboardSectionSkeleton(lines: 6),
                error: (error, _) => _SectionInlineError(
                  message: error.toString().replaceFirst('Exception: ', ''),
                  onRetry: _reload,
                ),
                data: (sales) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 280,
                      child: _SalesTrendChart(points: sales.points),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _DashboardPill(
                          label:
                              'Peak hour: ${sales.peakHourLabel.isEmpty ? 'N/A' : sales.peakHourLabel}',
                        ),
                        _DashboardPill(
                          label:
                              'Previous sales: ${_currency(sales.previousTotal)}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );

            final paymentBreakdown = _DashboardSectionCard(
              title: 'Payment Breakdown',
              subtitle:
                  'Payment method split with actual values and share of paid sales.',
              child: dashboard == null
                  ? const _DashboardSectionSkeleton(lines: 4)
                  : _PaymentMethodPanel(
                      items: dashboard.paymentMethodSummary,
                      totalSales: dashboard.summary.totalSalesToday,
                      note: dashboard.paymentBreakdownNote,
                    ),
            );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: salesOverview),
                  const SizedBox(width: 20),
                  Expanded(flex: 4, child: paymentBreakdown),
                ],
              );
            }

            return Column(
              children: [
                salesOverview,
                SizedBox(height: isNarrowMobile ? 16 : 20),
                paymentBreakdown,
              ],
            );
          },
        ),
        SizedBox(height: isNarrowMobile ? 18 : 22),
        _DashboardSectionCard(
          title: 'Top Products',
          subtitle:
              'Best and weakest performers for the selected reporting period.',
          trailing: _DashboardViewAllLink(
            label: 'Open Menu',
            onTap: () => widget.onNavigateToSection(AdminSection.menu),
          ),
          child: dashboard == null
              ? const _DashboardSectionSkeleton(lines: 4)
              : _TopProductsPanel(
                  topItems: dashboard.topSellingItems,
                  lowItems: dashboard.lowPerformingItems,
                  onPromote: () =>
                      widget.onNavigateToSection(AdminSection.menu),
                ),
        ),
        SizedBox(height: isNarrowMobile ? 18 : 22),
        _DashboardSectionCard(
          title: 'Recent Orders',
          subtitle:
              'Open an order directly from the dashboard and scan live status movement.',
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in const {
                'today': 'Today',
                'week': 'This Week',
                'custom': 'Custom',
              }.entries)
                _DashboardTrendChip(
                  label: option.value,
                  selected: _recentOrdersFilter == option.key,
                  onTap: () {
                    setState(() {
                      _recentOrdersFilter = option.key;
                      _recentOrdersLimit = 10;
                    });
                  },
                ),
              _DashboardViewAllLink(
                label: 'View All',
                onTap: () => widget.onNavigateToSection(AdminSection.orders),
              ),
            ],
          ),
          onTap: () => widget.onNavigateToSection(AdminSection.orders),
          child: ordersAsync.when(
            loading: () => const _DashboardSectionSkeleton(lines: 5),
            error: (error, _) => _SectionInlineError(
              message: error.toString().replaceFirst('Exception: ', ''),
              onRetry: _reload,
            ),
            data: (orders) {
              if (orders.isEmpty) {
                return const _DashboardEmptyMessage(
                  message: 'No orders today',
                  title: 'No orders today',
                  icon: Icons.local_cafe_outlined,
                );
              }

              final hasMore =
                  dashboard != null &&
                  _recentOrdersForCurrentFilter(dashboard.recentOrders).length >
                      orders.length;

              return Column(
                children: [
                  const _RecentOrdersTableHeader(),
                  for (final order in orders)
                    _DashboardRecentOrderRow(
                      order: order,
                      onViewDetails: () => _openOrder(order),
                    ),
                  if (hasMore) ...[
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _recentOrdersLimit += 10;
                        });
                      },
                      child: const Text('Load more'),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryManagementScreen extends StatefulWidget {
  const _CategoryManagementScreen({required this.authController});

  final AuthController authController;

  @override
  State<_CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<_CategoryManagementScreen> {
  late Future<List<AdminCategory>> _categoriesFuture;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = _fetchCategories();
  }

  Future<List<AdminCategory>> _fetchCategories() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    return widget.authController.apiService.fetchAdminCategories(token);
  }

  Future<void> _reloadCategories() async {
    setState(() {
      _categoriesFuture = _fetchCategories();
    });

    await _categoriesFuture;
  }

  Future<void> _openCategoryDialog([AdminCategory? category]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _CategoryDialog(
        authController: widget.authController,
        category: category,
      ),
    );

    if (saved == true) {
      await _reloadCategories();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const SizedBox(
              width: 560,
              child: Text(
                'Manage the menu groups used across the Valco Cafe ordering flow. Categories can be renamed, reordered, and marked active or inactive without adding filler content.',
                style: TextStyle(color: Color(0xB3F5EDE0), height: 1.7),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _openCategoryDialog(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Category'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<AdminCategory>>(
          future: _categoriesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            if (snapshot.hasError) {
              return _AdminPanelCard(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Category data could not be loaded.',
                        style: TextStyle(
                          color: Color(0xFFF5EDE0),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        snapshot.error.toString().replaceFirst(
                          'Exception: ',
                          '',
                        ),
                        style: const TextStyle(
                          color: Color(0xB3F5EDE0),
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: _reloadCategories,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final categories = snapshot.data ?? const <AdminCategory>[];
            if (categories.isEmpty) {
              return const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'No categories have been created yet.',
                    style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
                  ),
                ),
              );
            }

            return _AdminPanelCard(
              child: Column(
                children: [
                  for (final category in categories)
                    _CategoryListRow(
                      category: category,
                      onEdit: () => _openCategoryDialog(category),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _StaffUserManagementScreen extends StatefulWidget {
  const _StaffUserManagementScreen({required this.authController});

  final AuthController authController;

  @override
  State<_StaffUserManagementScreen> createState() =>
      _StaffUserManagementScreenState();
}

class _StaffUserManagementScreenState
    extends State<_StaffUserManagementScreen> {
  late Future<AdminStaffData> _staffFuture;
  String _selectedUserFilter = 'all';

  @override
  void initState() {
    super.initState();
    _staffFuture = _fetchStaff();
  }

  Future<AdminStaffData> _fetchStaff() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    return widget.authController.apiService.fetchAdminStaff(token);
  }

  Future<void> _reload() async {
    setState(() {
      _staffFuture = _fetchStaff();
    });

    await _staffFuture;
  }

  Future<void> _openStaffDialog(
    List<RoleInfo> roles, [
    AdminStaffUser? user,
  ]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _StaffUserDialog(
        authController: widget.authController,
        roles: roles,
        user: user,
      ),
    );

    if (saved == true) {
      await _reload();
    }
  }

  Future<void> _toggleStaffStatus(AdminStaffUser user) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    await widget.authController.apiService.updateAdminStaffStatus(
      token: token,
      userId: user.id,
      isActive: !user.isActive,
    );

    await _reload();
  }

  Future<void> _archiveUser(AdminStaffUser user) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    await widget.authController.apiService.archiveAdminUser(
      token: token,
      userId: user.id,
    );

    await _reload();
  }

  Future<void> _restoreArchivedUser(AdminStaffUser user) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    await widget.authController.apiService.restoreAdminArchivedStaffUser(
      token: token,
      userId: user.id,
    );

    await _reload();
  }

  List<AdminStaffUser> _filteredUsers(AdminStaffData data) {
    if (_selectedUserFilter == 'archived') {
      return data.archivedUsers;
    }

    return data.users
        .where((user) {
          return switch (_selectedUserFilter) {
            'all' => true,
            'active' => user.isActive,
            'deactivated' => !user.isActive,
            _ => user.role?.slug == _selectedUserFilter,
          };
        })
        .toList(growable: false);
  }

  String _emptyStateMessage(AdminStaffData data) {
    if (_selectedUserFilter == 'archived') {
      return data.archivedUsers.isEmpty
          ? 'No archived users found.'
          : 'No archived users match the selected filter.';
    }

    if (data.users.isEmpty) {
      return 'No users have been loaded yet.';
    }

    return 'No users match the selected filter.';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AdminStaffData>(
      future: _staffFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _AdminPanelCard(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return _AdminPanelCard(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'User data could not be loaded.',
                    style: TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    style: const TextStyle(
                      color: Color(0xB3F5EDE0),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final filteredUsers = _filteredUsers(data);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const SizedBox(
                  width: 620,
                  child: Text(
                    'Manage staff and customer account status.',
                    style: TextStyle(color: Color(0xB3F5EDE0), height: 1.7),
                  ),
                ),
                FilledButton.icon(
                  onPressed: data.staffRoles.isEmpty
                      ? null
                      : () => _openStaffDialog(data.staffRoles),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Add Staff User'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _AdminFilterBar(
              label: 'Filter users',
              children: [
                _AdminFilterChip(
                  label: 'All',
                  selected: _selectedUserFilter == 'all',
                  onTap: () {
                    setState(() {
                      _selectedUserFilter = 'all';
                    });
                  },
                ),
                for (final role in data.roles)
                  _AdminFilterChip(
                    label: role.name,
                    selected: _selectedUserFilter == role.slug,
                    onTap: () {
                      setState(() {
                        _selectedUserFilter = role.slug;
                      });
                    },
                  ),
                _AdminFilterChip(
                  label: 'Active',
                  selected: _selectedUserFilter == 'active',
                  onTap: () {
                    setState(() {
                      _selectedUserFilter = 'active';
                    });
                  },
                ),
                _AdminFilterChip(
                  label: 'Deactivated',
                  selected: _selectedUserFilter == 'deactivated',
                  onTap: () {
                    setState(() {
                      _selectedUserFilter = 'deactivated';
                    });
                  },
                ),
                _AdminFilterChip(
                  label: 'Archived',
                  selected: _selectedUserFilter == 'archived',
                  onTap: () {
                    setState(() {
                      _selectedUserFilter = 'archived';
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (filteredUsers.isEmpty)
              _AdminPanelCard(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    _emptyStateMessage(data),
                    style: const TextStyle(
                      color: Color(0xCCF5EDE0),
                      height: 1.7,
                    ),
                  ),
                ),
              )
            else
              _AdminPanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final user in filteredUsers)
                      _StaffUserRow(
                        user: user,
                        onEdit: user.isCustomer || user.isArchived
                            ? null
                            : () => _openStaffDialog(data.staffRoles, user),
                        onToggleStatus: () => _toggleStaffStatus(user),
                        onArchive: user.isArchived || user.isActive
                            ? null
                            : () => _archiveUser(user),
                        onRestore: user.isArchived
                            ? () => _restoreArchivedUser(user)
                            : null,
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ReportsScreen extends StatefulWidget {
  const _ReportsScreen({required this.authController});

  final AuthController authController;

  @override
  State<_ReportsScreen> createState() => _ReportsScreenState();
}

class _AdminFilterBar extends StatelessWidget {
  const _AdminFilterBar({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF17100C),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x16F5EDE0)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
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
                letterSpacing: 0.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _AdminFilterChip extends StatelessWidget {
  const _AdminFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0x1FD4A04A) : const Color(0xFF211611),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? const Color(0xFFD4A04A)
                  : const Color(0x26F5EDE0),
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x22D4A04A),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: Color(0xFFF6E0BA),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? const Color(0xFFF9E8C8)
                      : const Color(0xD9F5EDE0),
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportsScreenState extends State<_ReportsScreen> {
  late Future<Object?> _reportsFuture;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _reportsFuture = _fetchReports();
  }

  Future<Object?> _fetchReports() async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    final results = await Future.wait([
      widget.authController.apiService.fetchAdminReports(
        token: token,
        date: _dateOnly(_selectedDate),
      ),
      widget.authController.apiService.fetchAdminOrders(token: token),
    ]);

    final reports = results[0] as AdminReportData;
    final orders = (results[1] as List<AdminOrder>)
        .where((order) {
          final orderedAt = order.orderedAt?.toLocal();
          if (orderedAt == null) return false;
          final selected = _selectedDate.toLocal();
          return orderedAt.year == selected.year &&
              orderedAt.month == selected.month &&
              orderedAt.day == selected.day;
        })
        .toList(growable: false);

    return (reports: reports, orders: orders);
  }

  Future<void> _reload() async {
    setState(() {
      _reportsFuture = _fetchReports();
    });

    await _reportsFuture;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _reportsFuture = _fetchReports();
      });
    }
  }

  Future<void> _printReport({
    required AdminReportData reports,
    required List<AdminOrder> orders,
  }) async {
    try {
      await printAdminReport(
        reports: reports,
        orders: orders,
        selectedDate: _selectedDate,
        generatedAt: DateTime.now(),
      );
    } on UnsupportedError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message ?? '$error')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Object?>(
      future: _reportsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _AdminPanelCard(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return _AdminPanelCard(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Report data could not be loaded.',
                    style: TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    style: const TextStyle(
                      color: Color(0xB3F5EDE0),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final reportBundle = snapshot.data!;
        final reports = reportBundle is AdminReportData
            ? reportBundle
            : (reportBundle
                      as ({AdminReportData reports, List<AdminOrder> orders}))
                  .reports;
        final orders = reportBundle is AdminReportData
            ? const <AdminOrder>[]
            : (reportBundle
                      as ({AdminReportData reports, List<AdminOrder> orders}))
                  .orders;
        final averageOrderValue = reports.orderSummary.totalOrders <= 0
            ? 0.0
            : reports.dailySales.totalPaidSales /
                  reports.orderSummary.totalOrders;
        final sourceSummaryLine = reports.sourceSummary.isEmpty
            ? 'No order source data is available for the selected date.'
            : reports.sourceSummary
                  .map(
                    (item) => '${_formatEnumLabel(item.source)} ${item.total}',
                  )
                  .join('  ·  ');

        final actions = Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              label: Text(_dateOnly(_selectedDate)),
            ),
            OutlinedButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Refresh'),
            ),
            OutlinedButton.icon(
              onPressed: () => _printReport(reports: reports, orders: orders),
              icon: const Icon(Icons.print_outlined, size: 18),
              label: const Text('Print Report'),
            ),
          ],
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AdminPanelCard(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final stacked = constraints.maxWidth < 980;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (stacked) ...[
                          const Text(
                            'Detailed daily reporting built from real orders and payments, arranged for fast review instead of dashboard cards.',
                            style: TextStyle(
                              color: Color(0xB3F5EDE0),
                              height: 1.7,
                            ),
                          ),
                          const SizedBox(height: 16),
                          actions,
                        ] else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Detailed daily reporting built from real orders and payments, arranged for fast review instead of dashboard cards.',
                                  style: TextStyle(
                                    color: Color(0xB3F5EDE0),
                                    height: 1.7,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 24),
                              Flexible(child: actions),
                            ],
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
            _AdminPanelCard(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Wrap(
                  spacing: 28,
                  runSpacing: 18,
                  children: [
                    _ReportSummaryMetric(
                      label: 'Total Sales',
                      value: _currency(reports.dailySales.totalPaidSales),
                    ),
                    _ReportSummaryMetric(
                      label: 'Total Orders',
                      value: reports.orderSummary.totalOrders.toString(),
                    ),
                    _ReportSummaryMetric(
                      label: 'Completed',
                      value: reports.orderSummary.completed.toString(),
                    ),
                    _ReportSummaryMetric(
                      label: 'Pending',
                      value: reports.orderSummary.pending.toString(),
                    ),
                    _ReportSummaryMetric(
                      label: 'Average Order Value',
                      value: _currency(averageOrderValue),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            _AdminPanelCard(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ReportSectionHeading(
                      title: 'Orders Table',
                      subtitle:
                          'Order-level detail for the selected reporting date.',
                    ),
                    const SizedBox(height: 20),
                    _ReportOrdersTable(orders: orders),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 980;
                final statusCard = _AdminPanelCard(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _ReportSectionHeading(
                          title: 'Status Breakdown',
                          subtitle:
                              'Status counts arranged as a clean operational summary.',
                        ),
                        const SizedBox(height: 16),
                        _ReportStatusBreakdown(
                          rows: [
                            ('Pending', reports.orderSummary.pending),
                            ('Paid', reports.orderSummary.paid),
                            ('Preparing', reports.orderSummary.preparing),
                            ('Ready', reports.orderSummary.ready),
                            (
                              'Out for Delivery',
                              reports.orderSummary.outForDelivery,
                            ),
                            ('Completed', reports.orderSummary.completed),
                            ('Cancelled', reports.orderSummary.cancelled),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
                final sourceCard = _AdminPanelCard(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _ReportSectionHeading(
                          title: 'Source Summary',
                          subtitle:
                              'Order source distribution for the selected day.',
                        ),
                        const SizedBox(height: 16),
                        Text(
                          sourceSummaryLine,
                          style: const TextStyle(
                            color: _AdminCoffeePalette.textSoft,
                            fontSize: 13.2,
                            fontWeight: FontWeight.w500,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                );

                if (stacked) {
                  return Column(
                    children: [
                      statusCard,
                      const SizedBox(height: 18),
                      sourceCard,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: statusCard),
                    const SizedBox(width: 18),
                    Expanded(child: sourceCard),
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

class _ReportSummaryMetric extends StatelessWidget {
  const _ReportSummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _AdminCoffeePalette.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: _AdminCoffeePalette.text,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ReportSectionHeading extends StatelessWidget {
  const _ReportSectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _AdminCoffeePalette.text,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: _AdminCoffeePalette.textSoft,
            fontSize: 12.8,
            fontWeight: FontWeight.w500,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _ReportOrdersTable extends StatelessWidget {
  const _ReportOrdersTable({required this.orders});

  final List<AdminOrder> orders;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const _DashboardEmptyMessage(
        title: 'No orders found',
        message: 'There are no reportable orders for the selected date.',
        icon: Icons.receipt_long_outlined,
      );
    }

    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: _AdminCoffeePalette.border),
          bottom: BorderSide(color: _AdminCoffeePalette.border),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 980),
          child: Column(
            children: [
              const _ReportOrdersTableHeader(),
              for (final order in orders) _ReportOrdersTableRow(order: order),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportOrdersTableHeader extends StatelessWidget {
  const _ReportOrdersTableHeader();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(0, 0, 0, 8),
      child: Row(
        children: [
          _ReportTableCell.flex(flex: 2, child: _ReportHeaderText('Order ID')),
          _ReportTableCell.flex(flex: 3, child: _ReportHeaderText('Customer')),
          _ReportTableCell.flex(flex: 2, child: _ReportHeaderText('Type')),
          _ReportTableCell.flex(flex: 3, child: _ReportHeaderText('Items')),
          _ReportTableCell.flex(flex: 2, child: _ReportHeaderText('Total')),
          _ReportTableCell.flex(flex: 2, child: _ReportHeaderText('Status')),
          _ReportTableCell.flex(flex: 2, child: _ReportHeaderText('Time')),
        ],
      ),
    );
  }
}

class _ReportOrdersTableRow extends StatelessWidget {
  const _ReportOrdersTableRow({required this.order});

  final AdminOrder order;

  @override
  Widget build(BuildContext context) {
    final itemsLabel = order.items.isEmpty
        ? 'No items'
        : order.items
              .map((item) => '${item.quantity}x ${item.itemName}')
              .join(', ');

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _AdminCoffeePalette.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ReportTableCell.flex(
            flex: 2,
            child: Text(
              order.orderNumber,
              style: const TextStyle(
                color: _AdminCoffeePalette.accent,
                fontSize: 12.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _ReportTableCell.flex(
            flex: 3,
            child: Text(
              order.displayCustomerName,
              style: const TextStyle(
                color: _AdminCoffeePalette.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _ReportTableCell.flex(
            flex: 2,
            child: Text(
              _formatEnumLabel(order.fulfillmentType ?? order.orderType),
              style: const TextStyle(
                color: _AdminCoffeePalette.textSoft,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _ReportTableCell.flex(
            flex: 3,
            child: Text(
              itemsLabel,
              style: const TextStyle(
                color: _AdminCoffeePalette.textSoft,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
            ),
          ),
          _ReportTableCell.flex(
            flex: 2,
            child: Text(
              _currency(order.total),
              style: const TextStyle(
                color: _AdminCoffeePalette.text,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _ReportTableCell.flex(
            flex: 2,
            child: Text(
              _formatEnumLabel(order.status),
              style: TextStyle(
                color: _statusTone(order.status),
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _ReportTableCell.flex(
            flex: 2,
            child: Text(
              _timeOnly(order.orderedAt ?? order.createdAt),
              style: const TextStyle(
                color: _AdminCoffeePalette.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportHeaderText extends StatelessWidget {
  const _ReportHeaderText(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        color: _AdminCoffeePalette.textMuted,
        fontSize: 11,
        letterSpacing: 1.0,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _ReportTableCell extends StatelessWidget {
  const _ReportTableCell.flex({required this.flex, required this.child});

  final int flex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Padding(padding: const EdgeInsets.only(right: 14), child: child),
    );
  }
}

Color _statusTone(String status) {
  switch (status.toLowerCase()) {
    case 'completed':
      return _AdminCoffeePalette.sage;
    case 'pending':
    case 'pending_payment':
      return _AdminCoffeePalette.cinnamon;
    case 'cancelled':
      return _AdminCoffeePalette.berry;
    case 'preparing':
    case 'ready':
    case 'processing':
    case 'out_for_delivery':
      return _AdminCoffeePalette.mocha;
    default:
      return _AdminCoffeePalette.textSoft;
  }
}

class _ReportStatusBreakdown extends StatelessWidget {
  const _ReportStatusBreakdown({required this.rows});

  final List<(String, int)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: _AdminCoffeePalette.border),
          bottom: BorderSide(color: _AdminCoffeePalette.border),
        ),
      ),
      child: Column(
        children: [
          for (var index = 0; index < rows.length; index++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: index == 0
                  ? null
                  : const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: _AdminCoffeePalette.border),
                      ),
                    ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[index].$1,
                      style: const TextStyle(
                        color: _AdminCoffeePalette.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    rows[index].$2.toString(),
                    style: const TextStyle(
                      color: _AdminCoffeePalette.textSoft,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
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

class _SettingsScreen extends StatefulWidget {
  const _SettingsScreen({required this.authController});

  final AuthController authController;

  @override
  State<_SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenData {
  const _SettingsScreenData({required this.setting, required this.ourStory});

  final AdminSetting setting;
  final OurStoryContent ourStory;
}

class _SettingsScreenState extends State<_SettingsScreen> {
  late Future<_SettingsScreenData> _settingsFuture;

  @override
  void initState() {
    super.initState();
    _settingsFuture = _fetchSettings();
  }

  Future<_SettingsScreenData> _fetchSettings() async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    final results = await Future.wait([
      widget.authController.apiService.fetchAdminSettings(token),
      widget.authController.apiService.fetchOurStoryContent(),
    ]);

    return _SettingsScreenData(
      setting: results[0] as AdminSetting,
      ourStory: results[1] as OurStoryContent,
    );
  }

  Future<void> _reload() async {
    setState(() {
      _settingsFuture = _fetchSettings();
    });

    await _settingsFuture;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_SettingsScreenData>(
      future: _settingsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _AdminPanelCard(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return _AdminPanelCard(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Settings could not be loaded.',
                    style: TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    style: const TextStyle(
                      color: Color(0xB3F5EDE0),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        return _SettingsForm(
          authController: widget.authController,
          setting: snapshot.data!.setting,
          ourStory: snapshot.data!.ourStory,
          onSaved: _reload,
        );
      },
    );
  }
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({
    required this.authController,
    required this.setting,
    required this.ourStory,
    required this.onSaved,
  });

  final AuthController authController;
  final AdminSetting setting;
  final OurStoryContent ourStory;
  final Future<void> Function() onSaved;

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  static const _soundSourceOptions = <String, String>{
    'default': 'Default sounds',
    'custom': 'Custom uploaded MP3',
  };
  static const _soundPresetOptions = <String, String>{
    'bell': 'Bell',
    'chime': 'Chime',
    'alert': 'Alert',
  };

  final _formKey = GlobalKey<FormState>();
  final AudioPlayer _previewPlayer = AudioPlayer();
  static const int _maxOurStoryImageBytes = 5 * 1024 * 1024;
  late final TextEditingController _cafeNameController;
  late final TextEditingController _logoUrlController;
  late final TextEditingController _contactPhoneController;
  late final TextEditingController _contactEmailController;
  late final TextEditingController _ourStoryTitleController;
  late final TextEditingController _ourStoryLabelController;
  late final TextEditingController _ourStoryDescription1Controller;
  late final TextEditingController _ourStoryDescription2Controller;
  late final TextEditingController _ourStoryImageAltController;
  late String _notificationSoundSource;
  late String _notificationSoundPreset;
  String? _notificationSoundUrl;
  String? _ourStoryImageUrl;
  Uint8List? _ourStoryImageBytes;
  String? _ourStoryImageName;
  Uint8List? _pendingNotificationSoundBytes;
  String? _pendingNotificationSoundName;
  bool _isSaving = false;
  bool _isPreviewingSound = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _cafeNameController = TextEditingController(text: widget.setting.cafeName);
    _logoUrlController = TextEditingController(
      text: widget.setting.logoUrl ?? '',
    );
    _contactPhoneController = TextEditingController(
      text: widget.setting.contactPhone ?? '',
    );
    _contactEmailController = TextEditingController(
      text: widget.setting.contactEmail ?? '',
    );
    _ourStoryTitleController = TextEditingController(
      text: widget.ourStory.title,
    );
    _ourStoryLabelController = TextEditingController(
      text: widget.ourStory.label,
    );
    _ourStoryDescription1Controller = TextEditingController(
      text: widget.ourStory.descriptionParagraph1,
    );
    _ourStoryDescription2Controller = TextEditingController(
      text: widget.ourStory.descriptionParagraph2,
    );
    _ourStoryImageAltController = TextEditingController(
      text: widget.ourStory.imageAltText,
    );
    _notificationSoundSource = widget.setting.notificationSoundSource;
    _notificationSoundPreset = widget.setting.notificationSoundPreset;
    _notificationSoundUrl = widget.setting.notificationSoundUrl;
    _ourStoryImageUrl = widget.ourStory.imageUrl;
  }

  @override
  void dispose() {
    _previewPlayer.dispose();
    _cafeNameController.dispose();
    _logoUrlController.dispose();
    _contactPhoneController.dispose();
    _contactEmailController.dispose();
    _ourStoryTitleController.dispose();
    _ourStoryLabelController.dispose();
    _ourStoryDescription1Controller.dispose();
    _ourStoryDescription2Controller.dispose();
    _ourStoryImageAltController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _SettingsForm oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.setting != widget.setting ||
        oldWidget.ourStory != widget.ourStory) {
      _syncFormWithLatestWidgetData();
    }
  }

  String _notificationPresetAsset(String preset) {
    switch (preset) {
      case 'chime':
        return 'sounds/chime.wav';
      case 'alert':
        return 'sounds/alert.wav';
      case 'bell':
      default:
        return 'sounds/bell.wav';
    }
  }

  Future<void> _pickNotificationSound() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['mp3'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final picked = result.files.single;
    final fileName = picked.name;
    final bytes = picked.bytes;

    if (!fileName.toLowerCase().endsWith('.mp3')) {
      setState(() {
        _errorMessage = 'Only MP3 files are allowed.';
      });
      return;
    }

    if (picked.size > 2 * 1024 * 1024) {
      setState(() {
        _errorMessage = 'Custom sound must be 2MB or smaller.';
      });
      return;
    }

    if (bytes == null || bytes.isEmpty) {
      setState(() {
        _errorMessage = 'The selected MP3 could not be read.';
      });
      return;
    }

    setState(() {
      _pendingNotificationSoundBytes = bytes;
      _pendingNotificationSoundName = fileName;
      _notificationSoundSource = 'custom';
      _errorMessage = null;
    });
  }

  Future<void> _previewSelectedSound() async {
    setState(() {
      _isPreviewingSound = true;
      _errorMessage = null;
    });

    try {
      await _previewPlayer.stop();
      if (_notificationSoundSource == 'custom' &&
          (_notificationSoundUrl ?? '').isNotEmpty) {
        await _previewPlayer.play(UrlSource(_notificationSoundUrl!));
      } else {
        await _previewPlayer.play(
          AssetSource(_notificationPresetAsset(_notificationSoundPreset)),
        );
      }
    } catch (error) {
      setState(() {
        _errorMessage = 'Sound preview failed. Please try another sound.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPreviewingSound = false;
        });
      }
    }
  }

  Future<void> _pickOurStoryImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );

    final file = result?.files.single;
    if (file == null || file.bytes == null) {
      return;
    }

    final lowerName = file.name.toLowerCase();
    final allowed = ['.jpg', '.jpeg', '.png', '.webp'].any(lowerName.endsWith);
    if (!allowed) {
      setState(() {
        _errorMessage = 'Story image must be a JPG, JPEG, PNG, or WEBP file.';
      });
      return;
    }

    if (file.size > _maxOurStoryImageBytes) {
      setState(() {
        _errorMessage = 'Story image must be 5MB or smaller.';
      });
      return;
    }

    setState(() {
      _ourStoryImageBytes = file.bytes;
      _ourStoryImageName = file.name;
      _errorMessage = null;
    });
  }

  void _syncFormWithLatestWidgetData() {
    _cafeNameController.text = widget.setting.cafeName;
    _logoUrlController.text = widget.setting.logoUrl ?? '';
    _contactPhoneController.text = widget.setting.contactPhone ?? '';
    _contactEmailController.text = widget.setting.contactEmail ?? '';

    _ourStoryTitleController.text = widget.ourStory.title;
    _ourStoryLabelController.text = widget.ourStory.label;
    _ourStoryDescription1Controller.text =
        widget.ourStory.descriptionParagraph1;
    _ourStoryDescription2Controller.text =
        widget.ourStory.descriptionParagraph2;
    _ourStoryImageAltController.text = widget.ourStory.imageAltText;

    _notificationSoundSource = widget.setting.notificationSoundSource;
    _notificationSoundPreset = widget.setting.notificationSoundPreset;
    _notificationSoundUrl = widget.setting.notificationSoundUrl;
    _ourStoryImageUrl = widget.ourStory.imageUrl;
    _ourStoryImageBytes = null;
    _ourStoryImageName = null;
    _pendingNotificationSoundBytes = null;
    _pendingNotificationSoundName = null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _errorMessage = 'Your admin session is no longer available.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (_notificationSoundSource == 'custom' &&
          (_notificationSoundUrl ?? '').trim().isEmpty &&
          _pendingNotificationSoundBytes == null) {
        throw Exception('Select an MP3 first before saving custom sound.');
      }

      final result = await widget.authController.apiService
          .saveAdminSettingsWorkspace(
            token: token,
            cafeName: _cafeNameController.text.trim(),
            logoUrl: _logoUrlController.text.trim().isEmpty
                ? null
                : _logoUrlController.text.trim(),
            contactPhone: _contactPhoneController.text.trim().isEmpty
                ? null
                : _contactPhoneController.text.trim(),
            contactEmail: _contactEmailController.text.trim().isEmpty
                ? null
                : _contactEmailController.text.trim(),
            notificationSoundSource: _notificationSoundSource,
            notificationSoundPreset: _notificationSoundPreset,
            notificationSoundUrl: (_notificationSoundUrl ?? '').trim().isEmpty
                ? null
                : _notificationSoundUrl!.trim(),
            ourStoryTitle: _ourStoryTitleController.text.trim(),
            ourStoryLabel: _ourStoryLabelController.text.trim(),
            ourStoryDescriptionParagraph1: _ourStoryDescription1Controller.text
                .trim(),
            ourStoryDescriptionParagraph2: _ourStoryDescription2Controller.text
                .trim(),
            ourStoryImageAltText: _ourStoryImageAltController.text.trim(),
            ourStoryImageFile: _ourStoryImageBytes != null
                ? AdminUploadFile(
                    fileName: _ourStoryImageName ?? 'our-story.jpg',
                    bytes: _ourStoryImageBytes!,
                  )
                : null,
            notificationSoundFile: _pendingNotificationSoundBytes != null
                ? AdminUploadFile(
                    fileName:
                        _pendingNotificationSoundName ?? 'barista-sound.mp3',
                    bytes: _pendingNotificationSoundBytes!,
                  )
                : null,
          );

      if (mounted) {
        setState(() {
          _notificationSoundUrl = result.setting.notificationSoundUrl;
          _notificationSoundSource = result.setting.notificationSoundSource;
          _notificationSoundPreset = result.setting.notificationSoundPreset;
          _ourStoryImageUrl = result.ourStory.imageUrl;
          _ourStoryImageBytes = null;
          _ourStoryImageName = null;
          _pendingNotificationSoundBytes = null;
          _pendingNotificationSoundName = null;
        });
      }

      await widget.onSaved();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved successfully.')),
        );
      }
    } catch (error) {
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration(
    String label, {
    String? hint,
    String? helper,
    bool alignLabelWithHint = false,
  }) {
    const borderColor = Color(0x24F5EDE0);
    const focusColor = Color(0x8FD4A04A);

    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      alignLabelWithHint: alignLabelWithHint,
      filled: true,
      fillColor: const Color(0xFF241712),
      labelStyle: const TextStyle(
        color: Color(0xFFF1E0C6),
        fontSize: 13.4,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: const TextStyle(color: Color(0x8CF5EDE0), fontSize: 13.4),
      helperStyle: const TextStyle(
        color: Color(0xB3F5EDE0),
        fontSize: 12.2,
        height: 1.4,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: focusColor, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFC96D63)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE08B80), width: 1.2),
      ),
    );
  }

  static const TextStyle _fieldTextStyle = TextStyle(
    color: Color(0xFFF8F1E7),
    fontSize: 14.8,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );

  Widget _buildSettingsSection({
    required String eyebrow,
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0x66140C08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x18F5EDE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: const TextStyle(
              color: Color(0xFFF2D08C),
              fontSize: 11.2,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFF5EDE0),
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                color: Color(0xB3F5EDE0),
                fontSize: 13.2,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _buildOurStoryPreview(bool wideLayout) {
    final previewImage = _ourStoryImageBytes != null
        ? Image.memory(_ourStoryImageBytes!, fit: BoxFit.cover)
        : (_ourStoryImageUrl ?? '').trim().isNotEmpty
        ? Image.network(
            _ourStoryImageUrl!,
            fit: BoxFit.cover,
            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (context, error, stackTrace) =>
                Image.asset('assets/images/valcologo.png', fit: BoxFit.cover),
          )
        : Image.asset('assets/images/valcologo.png', fit: BoxFit.cover);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1B120E),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x24F5EDE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Homepage Preview',
            style: TextStyle(
              color: Color(0xFFF5EDE0),
              fontSize: 15.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          wideLayout
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: _buildOurStoryPreviewCopy()),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 4,
                      child: _buildOurStoryPreviewImage(previewImage),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _buildOurStoryPreviewCopy(),
                    const SizedBox(height: 16),
                    _buildOurStoryPreviewImage(previewImage),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildOurStoryPreviewCopy() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _ourStoryLabelController.text.trim().toUpperCase(),
          style: const TextStyle(
            color: Color(0xFFD4A04A),
            fontSize: 10.8,
            letterSpacing: 2.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _ourStoryTitleController.text.trim().isEmpty
              ? 'Our Story headline preview'
              : _ourStoryTitleController.text.trim(),
          style: const TextStyle(
            color: Color(0xFFF5EDE0),
            fontSize: 31,
            fontFamily: 'Georgia',
            height: 1.02,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          _ourStoryDescription1Controller.text.trim().isEmpty
              ? 'Your first paragraph will appear here.'
              : _ourStoryDescription1Controller.text.trim(),
          style: const TextStyle(color: Color(0xD8F5EDE0), height: 1.6),
        ),
        const SizedBox(height: 12),
        Text(
          _ourStoryDescription2Controller.text.trim().isEmpty
              ? 'Your second paragraph will appear here.'
              : _ourStoryDescription2Controller.text.trim(),
          style: const TextStyle(color: Color(0xC9F5EDE0), height: 1.7),
        ),
      ],
    );
  }

  Widget _buildOurStoryPreviewImage(Widget image) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 280,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2C1A10), Color(0xFF120A07)],
          ),
        ),
        child: image,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: const InputDecorationTheme(
          floatingLabelStyle: TextStyle(
            color: Color(0xFFF3E5CF),
            fontWeight: FontWeight.w700,
          ),
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: Color(0xFFD4A04A),
          selectionColor: Color(0x44D4A04A),
          selectionHandleColor: Color(0xFFD4A04A),
        ),
      ),
      child: _AdminPanelCard(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns = constraints.maxWidth >= 1080;
                final fieldWidth = twoColumns
                    ? (constraints.maxWidth - 56) / 2
                    : constraints.maxWidth;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0x221F140D), Color(0x10120A07)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0x18F5EDE0)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color(0x1FD4A04A),
                              borderRadius: BorderRadius.all(
                                Radius.circular(14),
                              ),
                              border: Border.fromBorderSide(
                                BorderSide(color: Color(0x35D4A04A)),
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(
                                Icons.tune_rounded,
                                color: Color(0xFFF2D08C),
                                size: 20,
                              ),
                            ),
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Business Settings Workspace',
                                  style: TextStyle(
                                    color: Color(0xFFF5EDE0),
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Update the approved cafe identity, contact details, delivery fee, homepage Our Story content, and operating hours used by the MVP without touching unrelated system settings.',
                                  style: TextStyle(
                                    color: Color(0xB3F5EDE0),
                                    height: 1.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x33A63B32),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0x55E08B80)),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFFF5B2A9),
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _buildSettingsSection(
                      eyebrow: 'CAFE PROFILE',
                      title: 'Brand and contact details',
                      subtitle:
                          'These details appear across the admin, kiosk, and ordering flow.',
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          SizedBox(
                            width: fieldWidth,
                            child: TextFormField(
                              controller: _cafeNameController,
                              style: _fieldTextStyle,
                              decoration: _fieldDecoration('Cafe Name'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Cafe name is required.';
                                }
                                return null;
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: TextFormField(
                              controller: _logoUrlController,
                              style: _fieldTextStyle,
                              decoration: _fieldDecoration(
                                'Logo URL',
                                hint: 'https://example.com/logo.png',
                              ),
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: TextFormField(
                              controller: _contactPhoneController,
                              style: _fieldTextStyle,
                              decoration: _fieldDecoration('Contact Phone'),
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: TextFormField(
                              controller: _contactEmailController,
                              style: _fieldTextStyle,
                              decoration: _fieldDecoration('Contact Email'),
                              validator: (value) {
                                final text = value?.trim() ?? '';
                                if (text.isNotEmpty && !text.contains('@')) {
                                  return 'Enter a valid email.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildSettingsSection(
                      eyebrow: 'OUR STORY CONTENT',
                      title: 'Homepage story editor',
                      subtitle:
                          'Customize the homepage Our Story section with editable copy and a replacement image without changing code.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: [
                              SizedBox(
                                width: fieldWidth,
                                child: TextFormField(
                                  controller: _ourStoryTitleController,
                                  style: _fieldTextStyle,
                                  onChanged: (_) => setState(() {}),
                                  decoration: _fieldDecoration(
                                    'Title / Headline',
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return 'Headline is required.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: fieldWidth,
                                child: TextFormField(
                                  controller: _ourStoryLabelController,
                                  style: _fieldTextStyle,
                                  onChanged: (_) => setState(() {}),
                                  decoration: _fieldDecoration(
                                    'Short Label Text',
                                    hint: 'ABOUT VALCO CAFE',
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return 'Label text is required.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: twoColumns
                                    ? fieldWidth
                                    : constraints.maxWidth,
                                child: TextFormField(
                                  controller: _ourStoryDescription1Controller,
                                  style: _fieldTextStyle,
                                  minLines: 3,
                                  maxLines: 5,
                                  onChanged: (_) => setState(() {}),
                                  decoration: _fieldDecoration(
                                    'Description Paragraph 1',
                                    alignLabelWithHint: true,
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return 'Paragraph 1 is required.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: twoColumns
                                    ? fieldWidth
                                    : constraints.maxWidth,
                                child: TextFormField(
                                  controller: _ourStoryDescription2Controller,
                                  style: _fieldTextStyle,
                                  minLines: 3,
                                  maxLines: 5,
                                  onChanged: (_) => setState(() {}),
                                  decoration: _fieldDecoration(
                                    'Description Paragraph 2',
                                    alignLabelWithHint: true,
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return 'Paragraph 2 is required.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(
                                width: twoColumns
                                    ? fieldWidth
                                    : constraints.maxWidth,
                                child: TextFormField(
                                  controller: _ourStoryImageAltController,
                                  style: _fieldTextStyle,
                                  decoration: _fieldDecoration(
                                    'Image Alt Text',
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return 'Alt text is required.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF241712),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0x24F5EDE0),
                              ),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: twoColumns
                                        ? constraints.maxWidth - 340
                                        : constraints.maxWidth,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Story Image',
                                        style: TextStyle(
                                          color: Color(0xFFF5EDE0),
                                          fontSize: 14.8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _ourStoryImageBytes != null
                                            ? 'New image selected: ${_ourStoryImageName ?? 'story-image'}'
                                            : (_ourStoryImageUrl ?? '')
                                                  .trim()
                                                  .isNotEmpty
                                            ? 'Custom image uploaded and ready to keep or replace.'
                                            : 'Using the current default image until you upload a replacement.',
                                        style: const TextStyle(
                                          color: Color(0xB3F5EDE0),
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Accepted: JPG, JPEG, PNG, WEBP up to 5MB.',
                                        style: TextStyle(
                                          color: Color(0x8CF5EDE0),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : _pickOurStoryImage,
                                  icon: const Icon(Icons.image_outlined),
                                  label: Text(
                                    _ourStoryImageUrl?.isNotEmpty == true ||
                                            _ourStoryImageBytes != null
                                        ? 'Replace Image'
                                        : 'Upload Image',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildOurStoryPreview(twoColumns),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _buildSettingsSection(
                      eyebrow: 'NOTIFICATIONS',
                      title: 'Barista new order sound',
                      subtitle:
                          'Choose a default tone or upload a custom MP3 for new paid orders entering the barista queue.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: _soundSourceOptions.entries
                                .map((entry) {
                                  final selected =
                                      _notificationSoundSource == entry.key;
                                  return ChoiceChip(
                                    label: Text(entry.value),
                                    selected: selected,
                                    onSelected: _isSaving
                                        ? null
                                        : (_) {
                                            setState(() {
                                              _notificationSoundSource =
                                                  entry.key;
                                            });
                                          },
                                  );
                                })
                                .toList(growable: false),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<String>(
                              key: ValueKey(_notificationSoundPreset),
                              initialValue: _notificationSoundPreset,
                              dropdownColor: const Color(0xFF241712),
                              style: _fieldTextStyle,
                              decoration: _fieldDecoration(
                                'Default Sound',
                                helper:
                                    'Used when custom MP3 is not selected or cannot be loaded.',
                              ),
                              items: _soundPresetOptions.entries
                                  .map(
                                    (entry) => DropdownMenuItem<String>(
                                      value: entry.key,
                                      child: Text(entry.value),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: _isSaving
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      setState(() {
                                        _notificationSoundPreset = value;
                                      });
                                    },
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF241712),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0x24F5EDE0),
                              ),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: twoColumns
                                        ? constraints.maxWidth - 360
                                        : constraints.maxWidth,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Custom MP3 Upload',
                                        style: TextStyle(
                                          color: Color(0xFFF5EDE0),
                                          fontSize: 14.8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _pendingNotificationSoundBytes != null
                                            ? 'New MP3 selected: ${_pendingNotificationSoundName ?? 'custom-sound.mp3'}'
                                            : (_notificationSoundUrl ?? '')
                                                  .trim()
                                                  .isNotEmpty
                                            ? 'Uploaded and ready to use.'
                                            : 'Select a 2MB max MP3 file and save changes to upload it.',
                                        style: const TextStyle(
                                          color: Color(0xB3F5EDE0),
                                          height: 1.5,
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
                                      onPressed: _isSaving
                                          ? null
                                          : _pickNotificationSound,
                                      icon: Icon(
                                        _pendingNotificationSoundBytes != null
                                            ? Icons.check_circle_outline
                                            : Icons.upload_file_outlined,
                                      ),
                                      label: Text(
                                        _pendingNotificationSoundBytes != null
                                            ? 'Replace MP3'
                                            : 'Select Custom Sound',
                                      ),
                                    ),
                                    FilledButton.tonalIcon(
                                      onPressed:
                                          _isSaving ||
                                              _isPreviewingSound ||
                                              (_notificationSoundSource ==
                                                      'custom' &&
                                                  (_notificationSoundUrl ?? '')
                                                      .trim()
                                                      .isEmpty)
                                          ? null
                                          : _previewSelectedSound,
                                      icon: Icon(
                                        _isPreviewingSound
                                            ? Icons.hourglass_top_rounded
                                            : Icons.play_arrow_rounded,
                                      ),
                                      label: Text(
                                        _isPreviewingSound
                                            ? 'Playing...'
                                            : 'Preview Sound',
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
                    const SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      decoration: BoxDecoration(
                        color: const Color(0x66140C08),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0x18F5EDE0)),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ready to apply changes',
                                  style: TextStyle(
                                    color: Color(0xFFF5EDE0),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Save only after checking the homepage story copy, image, email, delivery fee, and JSON schedule format.',
                                  style: TextStyle(
                                    color: Color(0xB3F5EDE0),
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          FilledButton.icon(
                            onPressed: _isSaving ? null : _submit,
                            icon: Icon(
                              _isSaving
                                  ? Icons.hourglass_top_rounded
                                  : Icons.save_outlined,
                            ),
                            label: Text(
                              _isSaving ? 'Saving...' : 'Save Changes',
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _MenuManagementScreen extends StatefulWidget {
  const _MenuManagementScreen({required this.authController});

  final AuthController authController;

  @override
  State<_MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<_MenuManagementScreen> {
  late Future<_MenuManagementData> _menuFuture;
  String _selectedCategoryFilter = 'all';
  final Set<int> _busyMenuItemIds = <int>{};
  bool? _isOpeningMenuDialog = false;
  bool? _isOpeningCategoryDialog = false;

  @override
  void initState() {
    super.initState();
    _menuFuture = _fetchData();
  }

  Future<_MenuManagementData> _fetchData() async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    final results = await Future.wait([
      widget.authController.apiService.fetchAdminMenuItems(token),
      widget.authController.apiService.fetchAdminCategories(token),
    ]);

    return _MenuManagementData(
      menuItems: results[0] as List<AdminMenuItem>,
      categories: results[1] as List<AdminCategory>,
    );
  }

  Future<void> _reload() async {
    setState(() {
      _menuFuture = _fetchData();
    });

    await _menuFuture;
  }

  void _showMenuFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFF8C3B33) : null,
      ),
    );
  }

  void _setMenuItemBusy(int menuItemId, bool busy) {
    if (!mounted) return;
    setState(() {
      if (busy) {
        _busyMenuItemIds.add(menuItemId);
      } else {
        _busyMenuItemIds.remove(menuItemId);
      }
    });
  }

  Future<void> _openMenuDialog(
    List<AdminCategory> categories, [
    AdminMenuItem? menuItem,
  ]) async {
    if (_isOpeningMenuDialog ?? false) return;

    setState(() {
      _isOpeningMenuDialog = true;
    });

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (context) => _MenuItemDialog(
          authController: widget.authController,
          categories: categories,
          menuItem: menuItem,
        ),
      );

      if (saved == true) {
        await _reload();
        _showMenuFeedback(
          menuItem == null
              ? 'Menu item added successfully.'
              : 'Menu item updated successfully.',
        );
      }
    } catch (error) {
      _showMenuFeedback(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningMenuDialog = false;
        });
      }
    }
  }

  Future<void> _openCategoryDialog([AdminCategory? category]) async {
    if (_isOpeningCategoryDialog ?? false) return;

    setState(() {
      _isOpeningCategoryDialog = true;
    });

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (context) => _CategoryDialog(
          authController: widget.authController,
          category: category,
        ),
      );

      if (saved == true) {
        await _reload();
        _showMenuFeedback(
          category == null
              ? 'Category added successfully.'
              : 'Category updated successfully.',
        );
      }
    } catch (error) {
      _showMenuFeedback(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningCategoryDialog = false;
        });
      }
    }
  }

  Future<void> _toggleAvailability(AdminMenuItem item) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    _setMenuItemBusy(item.id, true);
    try {
      await widget.authController.apiService.updateAdminMenuAvailability(
        token: token,
        menuItemId: item.id,
        isAvailable: !item.isAvailable,
      );
      await _reload();
      _showMenuFeedback(
        item.isAvailable
            ? '"${item.name}" marked unavailable.'
            : '"${item.name}" marked available.',
      );
    } catch (error) {
      _showMenuFeedback(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      _setMenuItemBusy(item.id, false);
    }
  }

  Future<void> _toggleVisibility(AdminMenuItem item) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    _setMenuItemBusy(item.id, true);
    try {
      await widget.authController.apiService.updateAdminMenuVisibility(
        token: token,
        menuItemId: item.id,
        isActive: !item.isActive,
      );
      await _reload();
      _showMenuFeedback(
        item.isActive
            ? '"${item.name}" hidden from the menu.'
            : '"${item.name}" is now visible.',
      );
    } catch (error) {
      _showMenuFeedback(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      _setMenuItemBusy(item.id, false);
    }
  }

  Future<void> _deleteMenuItem(AdminMenuItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A100B),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Archive Menu Item',
          style: TextStyle(
            color: Color(0xFFF8F1E7),
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Archive "${item.name}" from the active menu? You can restore it later from Archive.',
          style: const TextStyle(color: Color(0xCCF5EDE0), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB34E43),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    _setMenuItemBusy(item.id, true);
    try {
      await widget.authController.apiService.deleteAdminMenuItem(
        token: token,
        menuItemId: item.id,
      );
      await _reload();
      _showMenuFeedback('"${item.name}" archived successfully.');
    } catch (error) {
      _showMenuFeedback(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      _setMenuItemBusy(item.id, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_MenuManagementData>(
      future: _menuFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _AdminPanelCard(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return _AdminPanelCard(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Menu data could not be loaded.',
                    style: TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    style: const TextStyle(
                      color: Color(0xB3F5EDE0),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final categories = data.categories;
        final menuItems = data.menuItems;
        final selectedCategoryId = int.tryParse(_selectedCategoryFilter);
        final filteredMenuItems = selectedCategoryId == null
            ? menuItems
            : menuItems
                  .where((item) => item.categoryId == selectedCategoryId)
                  .toList(growable: false);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const SizedBox(
                  width: 620,
                  child: Text(
                    'Manage the real menu records used by the ordering flow. Each item is tied to an actual category and can be marked available or hidden without adding extra MVP fields.',
                    style: TextStyle(color: Color(0xB3F5EDE0), height: 1.7),
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: (_isOpeningCategoryDialog ?? false)
                          ? null
                          : () => _openCategoryDialog(),
                      icon: const Icon(Icons.category_outlined, size: 18),
                      label: Text(
                        (_isOpeningCategoryDialog ?? false)
                            ? 'Opening...'
                            : 'Add Category',
                      ),
                    ),
                    FilledButton.icon(
                      onPressed:
                          categories.isEmpty || (_isOpeningMenuDialog ?? false)
                          ? null
                          : () => _openMenuDialog(categories),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(
                        (_isOpeningMenuDialog ?? false)
                            ? 'Opening...'
                            : 'Add Menu Item',
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            _AdminFilterBar(
              label: 'Filter by category',
              children: [
                _AdminFilterChip(
                  label: 'All',
                  selected: _selectedCategoryFilter == 'all',
                  onTap: () {
                    setState(() {
                      _selectedCategoryFilter = 'all';
                    });
                  },
                ),
                for (final category in categories)
                  _AdminFilterChip(
                    label: category.name,
                    selected: _selectedCategoryFilter == category.id.toString(),
                    onTap: () {
                      setState(() {
                        _selectedCategoryFilter = category.id.toString();
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (categories.isEmpty)
              const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'Create at least one category before adding menu items.',
                    style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
                  ),
                ),
              )
            else if (menuItems.isEmpty)
              const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'No menu items have been added yet.',
                    style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
                  ),
                ),
              )
            else if (filteredMenuItems.isEmpty)
              const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'No menu items match the selected category filter.',
                    style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
                  ),
                ),
              )
            else
              _AdminPanelCard(
                child: Column(
                  children: [
                    for (final item in filteredMenuItems)
                      _MenuItemRow(
                        key: ValueKey('menu-item-${item.id}'),
                        item: item,
                        isBusy: _busyMenuItemIds.contains(item.id),
                        onEdit: () => _openMenuDialog(categories, item),
                        onToggleAvailability: () => _toggleAvailability(item),
                        onToggleVisibility: () => _toggleVisibility(item),
                        onDelete: () => _deleteMenuItem(item),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OrderManagementScreen extends StatefulWidget {
  const _OrderManagementScreen({required this.authController});

  final AuthController authController;

  @override
  State<_OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<_OrderManagementScreen> {
  static const _statusOptions = [
    '',
    'pending_payment',
    'paid',
    'preparing',
    'ready_for_handoff',
    'ready_for_rider',
    'rider_ready',
    'ready',
    'out_for_delivery',
    'delivered',
    'completed',
    'cancelled',
  ];

  static const _sourceOptions = ['', 'mobile_app', 'cashier'];
  static const _orderTypeOptions = ['', 'dine_in', 'pickup', 'delivery'];

  late Future<List<AdminOrder>> _ordersFuture;
  String _selectedStatus = '';
  String _selectedSource = '';
  String _selectedOrderType = '';

  @override
  void initState() {
    super.initState();
    _ordersFuture = _fetchOrders();
  }

  Future<List<AdminOrder>> _fetchOrders() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    final safeSource = _sourceOptions.contains(_selectedSource)
        ? _selectedSource
        : '';

    return widget.authController.apiService.fetchAdminOrders(
      token: token,
      status: _selectedStatus,
      source: safeSource,
      orderType: _selectedOrderType,
    );
  }

  Future<void> _reload() async {
    setState(() {
      _ordersFuture = _fetchOrders();
    });

    await _ordersFuture;
  }

  Future<void> _openOrderDetails(AdminOrder order) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => _OrderDetailsDialog(
        authController: widget.authController,
        orderId: order.id,
        title: 'Order Details',
        useKioskEndpoints: false,
      ),
    );

    if (changed == true) {
      await _reload();
    }
  }

  String _filterLabel(String value, String allLabel) {
    return value.isEmpty ? allLabel : _formatEnumLabel(value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Monitor the shared order flow for kiosk, app, and cashier transactions using the real orders table. Filter by status, source, or order type, then open an order to review items and update its status.',
          style: TextStyle(color: Color(0xB3F5EDE0), height: 1.7),
        ),
        const SizedBox(height: 20),
        _AdminPanelCard(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Wrap(
              spacing: 14,
              runSpacing: 14,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                _FilterDropdown(
                  label: 'Status',
                  value: _selectedStatus,
                  options: _statusOptions,
                  onChanged: (value) {
                    setState(() {
                      _selectedStatus = value;
                      _ordersFuture = _fetchOrders();
                    });
                  },
                  itemLabelBuilder: (value) =>
                      _filterLabel(value, 'All Statuses'),
                ),
                _FilterDropdown(
                  label: 'Source',
                  value: _selectedSource,
                  options: _sourceOptions,
                  onChanged: (value) {
                    setState(() {
                      _selectedSource = value;
                      _ordersFuture = _fetchOrders();
                    });
                  },
                  itemLabelBuilder: (value) =>
                      _filterLabel(value, 'All Sources'),
                ),
                _FilterDropdown(
                  label: 'Order Type',
                  value: _selectedOrderType,
                  options: _orderTypeOptions,
                  onChanged: (value) {
                    setState(() {
                      _selectedOrderType = value;
                      _ordersFuture = _fetchOrders();
                    });
                  },
                  itemLabelBuilder: (value) => _filterLabel(value, 'All Types'),
                ),
                OutlinedButton.icon(
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Refresh'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<AdminOrder>>(
          future: _ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            if (snapshot.hasError) {
              return _AdminPanelCard(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Order data could not be loaded.',
                        style: TextStyle(
                          color: Color(0xFFF5EDE0),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        snapshot.error.toString().replaceFirst(
                          'Exception: ',
                          '',
                        ),
                        style: const TextStyle(
                          color: Color(0xB3F5EDE0),
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: _reload,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final orders = snapshot.data ?? const <AdminOrder>[];
            if (orders.isEmpty) {
              return const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'No orders match the current filters.',
                    style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
                  ),
                ),
              );
            }

            return _AdminPanelCard(
              child: Column(
                children: [
                  for (final order in orders)
                    _OrderListRow(
                      order: order,
                      onViewDetails: () => _openOrderDetails(order),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

enum _ArchiveTab { orders, menuItems, users }

class _ArchiveManagementScreen extends StatefulWidget {
  const _ArchiveManagementScreen({required this.authController});

  final AuthController authController;

  @override
  State<_ArchiveManagementScreen> createState() =>
      _ArchiveManagementScreenState();
}

class _ArchiveManagementScreenState extends State<_ArchiveManagementScreen> {
  late Future<AdminArchiveOverview> _archiveFuture;
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _busyRestoreKeys = <String>{};

  _ArchiveTab _selectedTab = _ArchiveTab.orders;
  String _searchTerm = '';
  String _selectedOrderStatus = 'all';
  String _selectedOrderType = 'all';
  String _selectedOrderPaymentStatus = 'all';
  String _selectedOrderArchivedDate = 'all';
  String _selectedMenuCategory = 'all';
  String _selectedMenuAvailability = 'all';
  String _selectedMenuArchivedDate = 'all';
  String _selectedStaffRole = 'all';
  String _selectedStaffArchivedDate = 'all';

  @override
  void initState() {
    super.initState();
    _archiveFuture = _fetchArchive();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<AdminArchiveOverview> _fetchArchive() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    return widget.authController.apiService.fetchAdminArchiveOverview(token);
  }

  Future<void> _reload() async {
    setState(() {
      _archiveFuture = _fetchArchive();
    });

    await _archiveFuture;
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFF8C3B33) : null,
      ),
    );
  }

  Future<bool> _confirmRestore() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A100B),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Restore Record',
          style: TextStyle(
            color: Color(0xFFF8F1E7),
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Are you sure you want to restore this record?',
          style: TextStyle(color: Color(0xCCF5EDE0), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    return result == true;
  }

  Future<void> _restoreMenuItem(AdminArchivedMenuItem item) async {
    if (!await _confirmRestore()) {
      return;
    }

    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    final key = 'menu-${item.id}';
    setState(() => _busyRestoreKeys.add(key));

    try {
      await widget.authController.apiService.restoreAdminArchivedMenuItem(
        token: token,
        menuItemId: item.id,
      );
      await _reload();
      _showFeedback('"${item.itemName}" restored to the menu.');
    } catch (error) {
      _showFeedback(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyRestoreKeys.remove(key));
      }
    }
  }

  Future<void> _restoreStaff(AdminArchivedStaffUser user) async {
    if (!await _confirmRestore()) {
      return;
    }

    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    final key = 'staff-${user.id}';
    setState(() => _busyRestoreKeys.add(key));

    try {
      await widget.authController.apiService.restoreAdminArchivedStaffUser(
        token: token,
        userId: user.id,
      );
      await _reload();
      _showFeedback('"${user.staffName}" restored successfully.');
    } catch (error) {
      _showFeedback(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyRestoreKeys.remove(key));
      }
    }
  }

  Future<void> _openArchivedOrderDetails(AdminArchivedOrder order) async {
    await showDialog<bool>(
      context: context,
      builder: (context) => _OrderDetailsDialog(
        authController: widget.authController,
        orderId: order.id,
        title: 'Archived Order Details',
        useKioskEndpoints: false,
        readOnly: true,
      ),
    );
  }

  Future<void> _openArchivedMenuDetails(AdminArchivedMenuItem item) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _ArchiveSimpleDetailsDialog(
        title: 'Archived Menu Item',
        fields: [
          ('Item Name', item.itemName),
          ('Category', item.category),
          ('Price', _currency(item.price)),
          (
            'Previous Availability',
            item.availabilityBeforeArchive ? 'Available' : 'Unavailable',
          ),
          ('Date Archived', _formatAdminDateTime(item.dateArchived)),
          ('Archived By', item.archivedBy),
          ('Reason', item.reasonArchived),
        ],
      ),
    );
  }

  Future<void> _openArchivedStaffDetails(AdminArchivedStaffUser user) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _ArchiveSimpleDetailsDialog(
        title: 'Archived User Account',
        fields: [
          ('Name', user.staffName),
          ('Role', user.role),
          ('Email', user.email),
          if ((user.phone ?? '').isNotEmpty) ('Phone', user.phone!),
          if (user.createdAt != null)
            ('Created', _formatAdminDateTime(user.createdAt)),
          ('Last Active Date', _formatAdminDateTime(user.lastActiveDate)),
          if (user.lastOrderDate != null)
            ('Last Order Date', _formatAdminDateTime(user.lastOrderDate)),
          if ((user.statusBeforeArchive ?? '').isNotEmpty)
            (
              'Status Before Archive',
              _formatEnumLabel(user.statusBeforeArchive),
            ),
          ('Date Archived', _formatAdminDateTime(user.dateArchived)),
          ('Archived By', user.archivedBy),
          ('Reason', user.reasonArchived),
        ],
      ),
    );
  }

  bool _matchesArchivedDateFilter(DateTime? value, String filter) {
    if (filter == 'all' || value == null) {
      return true;
    }

    final now = DateTime.now();
    final archivedDate = value.toLocal();

    return switch (filter) {
      'last_7_days' => archivedDate.isAfter(
        now.subtract(const Duration(days: 7)),
      ),
      'last_30_days' => archivedDate.isAfter(
        now.subtract(const Duration(days: 30)),
      ),
      'older_than_30_days' => archivedDate.isBefore(
        now.subtract(const Duration(days: 30)),
      ),
      _ => true,
    };
  }

  List<AdminArchivedOrder> _filteredOrders(List<AdminArchivedOrder> orders) {
    final query = _searchTerm.trim().toLowerCase();

    return orders
        .where((order) {
          final matchesSearch =
              query.isEmpty ||
              order.orderNumber.toLowerCase().contains(query) ||
              order.customerName.toLowerCase().contains(query) ||
              order.reasonArchived.toLowerCase().contains(query);
          final matchesStatus =
              _selectedOrderStatus == 'all' ||
              order.finalStatus == _selectedOrderStatus;
          final matchesType =
              _selectedOrderType == 'all' ||
              order.orderType == _selectedOrderType;
          final matchesPayment =
              _selectedOrderPaymentStatus == 'all' ||
              order.paymentStatus == _selectedOrderPaymentStatus;
          final matchesArchivedDate = _matchesArchivedDateFilter(
            order.dateArchived,
            _selectedOrderArchivedDate,
          );

          return matchesSearch &&
              matchesStatus &&
              matchesType &&
              matchesPayment &&
              matchesArchivedDate;
        })
        .toList(growable: false);
  }

  List<AdminArchivedMenuItem> _filteredMenuItems(
    List<AdminArchivedMenuItem> items,
  ) {
    final query = _searchTerm.trim().toLowerCase();

    return items
        .where((item) {
          final matchesSearch =
              query.isEmpty ||
              item.itemName.toLowerCase().contains(query) ||
              item.category.toLowerCase().contains(query) ||
              item.reasonArchived.toLowerCase().contains(query);
          final matchesCategory =
              _selectedMenuCategory == 'all' ||
              item.category == _selectedMenuCategory;
          final matchesAvailability =
              _selectedMenuAvailability == 'all' ||
              (_selectedMenuAvailability == 'available' &&
                  item.availabilityBeforeArchive) ||
              (_selectedMenuAvailability == 'unavailable' &&
                  !item.availabilityBeforeArchive);
          final matchesArchivedDate = _matchesArchivedDateFilter(
            item.dateArchived,
            _selectedMenuArchivedDate,
          );

          return matchesSearch &&
              matchesCategory &&
              matchesAvailability &&
              matchesArchivedDate;
        })
        .toList(growable: false);
  }

  List<AdminArchivedStaffUser> _filteredStaff(
    List<AdminArchivedStaffUser> staff,
  ) {
    final query = _searchTerm.trim().toLowerCase();

    return staff
        .where((user) {
          final matchesSearch =
              query.isEmpty ||
              user.staffName.toLowerCase().contains(query) ||
              user.role.toLowerCase().contains(query) ||
              user.email.toLowerCase().contains(query) ||
              user.reasonArchived.toLowerCase().contains(query);
          final matchesRole =
              _selectedStaffRole == 'all' || user.role == _selectedStaffRole;
          final matchesArchivedDate = _matchesArchivedDateFilter(
            user.dateArchived,
            _selectedStaffArchivedDate,
          );

          return matchesSearch && matchesRole && matchesArchivedDate;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AdminArchiveOverview>(
      future: _archiveFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _AdminPanelCard(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return _AdminPanelCard(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Archive data could not be loaded.',
                    style: TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    style: const TextStyle(
                      color: Color(0xB3F5EDE0),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final archive = snapshot.data!;
        final filteredOrders = _filteredOrders(archive.orders);
        final filteredMenuItems = _filteredMenuItems(archive.menuItems);
        final filteredStaff = _filteredStaff(archive.users);
        final menuCategories =
            archive.menuItems.map((item) => item.category).toSet().toList()
              ..sort();
        final staffRoles =
            archive.users.map((item) => item.role).toSet().toList()..sort();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Keep inactive and finalized records out of the primary admin workflow while preserving them for audits, reporting, and safe restoration.',
              style: TextStyle(color: Color(0xB3F5EDE0), height: 1.7),
            ),
            const SizedBox(height: 20),
            _AdminPanelCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _ArchiveTabsBar(
                          tabs: [
                            _ArchiveTabConfig(
                              label: 'Orders',
                              count: archive.orders.length,
                              selected: _selectedTab == _ArchiveTab.orders,
                              onTap: () {
                                setState(() {
                                  _selectedTab = _ArchiveTab.orders;
                                });
                              },
                            ),
                            _ArchiveTabConfig(
                              label: 'Menu Items',
                              count: archive.menuItems.length,
                              selected: _selectedTab == _ArchiveTab.menuItems,
                              onTap: () {
                                setState(() {
                                  _selectedTab = _ArchiveTab.menuItems;
                                });
                              },
                            ),
                            _ArchiveTabConfig(
                              label: 'Users',
                              count: archive.users.length,
                              selected: _selectedTab == _ArchiveTab.users,
                              onTap: () {
                                setState(() {
                                  _selectedTab = _ArchiveTab.users;
                                });
                              },
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Refresh'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _searchTerm = value;
                        });
                      },
                      style: const TextStyle(color: _AdminCoffeePalette.text),
                      decoration: const InputDecoration(
                        labelText: 'Search archive records',
                        hintText:
                            'Search by order number, name, role, category, or reason',
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: _AdminCoffeePalette.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildActiveFilters(menuCategories, staffRoles),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            switch (_selectedTab) {
              _ArchiveTab.orders => _buildOrdersTab(filteredOrders),
              _ArchiveTab.menuItems => _buildMenuItemsTab(filteredMenuItems),
              _ArchiveTab.users => _buildStaffTab(filteredStaff),
            },
          ],
        );
      },
    );
  }

  Widget _buildActiveFilters(
    List<String> menuCategories,
    List<String> staffRoles,
  ) {
    switch (_selectedTab) {
      case _ArchiveTab.orders:
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _FilterDropdown(
              label: 'Final Status',
              value: _selectedOrderStatus,
              options: const ['all', 'completed', 'cancelled'],
              onChanged: (value) {
                setState(() {
                  _selectedOrderStatus = value;
                });
              },
              itemLabelBuilder: (value) => value == 'all'
                  ? 'All Final Statuses'
                  : _formatEnumLabel(value),
            ),
            _FilterDropdown(
              label: 'Order Type',
              value: _selectedOrderType,
              options: const ['all', 'dine_in', 'pickup', 'delivery'],
              onChanged: (value) {
                setState(() {
                  _selectedOrderType = value;
                });
              },
              itemLabelBuilder: (value) =>
                  value == 'all' ? 'All Order Types' : _formatEnumLabel(value),
            ),
            _FilterDropdown(
              label: 'Payment Status',
              value: _selectedOrderPaymentStatus,
              options: const ['all', 'pending', 'paid', 'failed'],
              onChanged: (value) {
                setState(() {
                  _selectedOrderPaymentStatus = value;
                });
              },
              itemLabelBuilder: (value) => value == 'all'
                  ? 'All Payment Statuses'
                  : _formatEnumLabel(value),
            ),
            _FilterDropdown(
              label: 'Date Archived',
              value: _selectedOrderArchivedDate,
              options: const [
                'all',
                'last_7_days',
                'last_30_days',
                'older_than_30_days',
              ],
              onChanged: (value) {
                setState(() {
                  _selectedOrderArchivedDate = value;
                });
              },
              itemLabelBuilder: _archiveDateFilterLabel,
            ),
          ],
        );
      case _ArchiveTab.menuItems:
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _FilterDropdown(
              label: 'Category',
              value: _selectedMenuCategory,
              options: ['all', ...menuCategories],
              onChanged: (value) {
                setState(() {
                  _selectedMenuCategory = value;
                });
              },
              itemLabelBuilder: (value) =>
                  value == 'all' ? 'All Categories' : value,
            ),
            _FilterDropdown(
              label: 'Availability Before Archive',
              value: _selectedMenuAvailability,
              options: const ['all', 'available', 'unavailable'],
              onChanged: (value) {
                setState(() {
                  _selectedMenuAvailability = value;
                });
              },
              itemLabelBuilder: (value) => switch (value) {
                'available' => 'Available Before Archive',
                'unavailable' => 'Unavailable Before Archive',
                _ => 'Any Availability',
              },
            ),
            _FilterDropdown(
              label: 'Date Archived',
              value: _selectedMenuArchivedDate,
              options: const [
                'all',
                'last_7_days',
                'last_30_days',
                'older_than_30_days',
              ],
              onChanged: (value) {
                setState(() {
                  _selectedMenuArchivedDate = value;
                });
              },
              itemLabelBuilder: _archiveDateFilterLabel,
            ),
          ],
        );
      case _ArchiveTab.users:
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _FilterDropdown(
              label: 'Role',
              value: _selectedStaffRole,
              options: ['all', ...staffRoles],
              onChanged: (value) {
                setState(() {
                  _selectedStaffRole = value;
                });
              },
              itemLabelBuilder: (value) => value == 'all' ? 'All Roles' : value,
            ),
            _FilterDropdown(
              label: 'Date Archived',
              value: _selectedStaffArchivedDate,
              options: const [
                'all',
                'last_7_days',
                'last_30_days',
                'older_than_30_days',
              ],
              onChanged: (value) {
                setState(() {
                  _selectedStaffArchivedDate = value;
                });
              },
              itemLabelBuilder: _archiveDateFilterLabel,
            ),
          ],
        );
    }
  }

  String _archiveDateFilterLabel(String value) => switch (value) {
    'last_7_days' => 'Archived in Last 7 Days',
    'last_30_days' => 'Archived in Last 30 Days',
    'older_than_30_days' => 'Archived More Than 30 Days Ago',
    _ => 'All Archived Dates',
  };

  Widget _buildOrdersTab(List<AdminArchivedOrder> orders) {
    if (orders.isEmpty) {
      return const _AdminPanelCard(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'No archived orders match the current search and filters.',
            style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
          ),
        ),
      );
    }

    return _AdminPanelCard(
      child: Column(
        children: [
          for (final order in orders)
            _ArchiveOrderRow(
              order: order,
              onViewDetails: () => _openArchivedOrderDetails(order),
            ),
        ],
      ),
    );
  }

  Widget _buildMenuItemsTab(List<AdminArchivedMenuItem> items) {
    if (items.isEmpty) {
      return const _AdminPanelCard(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'No archived menu items match the current search and filters.',
            style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
          ),
        ),
      );
    }

    return _AdminPanelCard(
      child: Column(
        children: [
          for (final item in items)
            _ArchiveMenuItemRow(
              item: item,
              isBusy: _busyRestoreKeys.contains('menu-${item.id}'),
              onViewDetails: () => _openArchivedMenuDetails(item),
              onRestore: () => _restoreMenuItem(item),
            ),
        ],
      ),
    );
  }

  Widget _buildStaffTab(List<AdminArchivedStaffUser> staff) {
    if (staff.isEmpty) {
      return const _AdminPanelCard(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'No inactive staff accounts match the current search and filters.',
            style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
          ),
        ),
      );
    }

    return _AdminPanelCard(
      child: Column(
        children: [
          for (final user in staff)
            _ArchiveStaffRow(
              user: user,
              isBusy: _busyRestoreKeys.contains('staff-${user.id}'),
              onViewDetails: () => _openArchivedStaffDetails(user),
              onRestore: () => _restoreStaff(user),
            ),
        ],
      ),
    );
  }
}

class _ArchiveTabConfig {
  const _ArchiveTabConfig({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
}

class _ArchiveTabsBar extends StatelessWidget {
  const _ArchiveTabsBar({required this.tabs});

  final List<_ArchiveTabConfig> tabs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x22150D09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x28C38F60)),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: tabs.map((tab) => _ArchiveTabButton(tab: tab)).toList(),
      ),
    );
  }
}

class _ArchiveTabButton extends StatelessWidget {
  const _ArchiveTabButton({required this.tab});

  final _ArchiveTabConfig tab;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: tab.onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: tab.selected ? const Color(0x36D9A46A) : Colors.transparent,
            border: Border.all(
              color: tab.selected
                  ? _AdminCoffeePalette.borderStrong
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tab.label,
                style: TextStyle(
                  color: tab.selected
                      ? _AdminCoffeePalette.text
                      : _AdminCoffeePalette.textSoft,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: tab.selected
                      ? const Color(0x24FFF0E0)
                      : _AdminCoffeePalette.accentSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tab.count.toString(),
                  style: const TextStyle(
                    color: _AdminCoffeePalette.cream,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchiveOrderRow extends StatelessWidget {
  const _ArchiveOrderRow({required this.order, required this.onViewDetails});

  final AdminArchivedOrder order;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14F5EDE0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 14,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.orderNumber,
                    style: const TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    order.customerName,
                    style: const TextStyle(
                      color: Color(0xB3F5EDE0),
                      fontSize: 14.5,
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: onViewDetails,
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('View Details'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MiniMeta(
                label: 'Order Type',
                value: _formatEnumLabel(order.orderType),
              ),
              _MiniMeta(
                label: 'Total Amount',
                value: _currency(order.totalAmount),
              ),
              _MiniMeta(
                label: 'Final Status',
                value: _formatEnumLabel(order.finalStatus),
              ),
              _MiniMeta(
                label: 'Payment Status',
                value: _formatEnumLabel(order.paymentStatus),
              ),
              _MiniMeta(
                label: 'Date Ordered',
                value: _formatAdminDateTime(order.dateOrdered),
              ),
              _MiniMeta(
                label: 'Date Archived',
                value: _formatAdminDateTime(order.dateArchived),
              ),
              _MiniMeta(label: 'Archived By', value: order.archivedBy),
            ],
          ),
          const SizedBox(height: 14),
          _ArchiveReasonBanner(reason: order.reasonArchived),
        ],
      ),
    );
  }
}

class _ArchiveMenuItemRow extends StatelessWidget {
  const _ArchiveMenuItemRow({
    required this.item,
    required this.isBusy,
    required this.onViewDetails,
    required this.onRestore,
  });

  final AdminArchivedMenuItem item;
  final bool isBusy;
  final VoidCallback onViewDetails;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isBusy ? 0.72 : 1,
      child: IgnorePointer(
        ignoring: isBusy,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0x14F5EDE0))),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 14,
                runSpacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    item.itemName,
                    style: const TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onViewDetails,
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('View Details'),
                      ),
                      FilledButton.icon(
                        onPressed: onRestore,
                        icon: const Icon(Icons.restore_rounded, size: 18),
                        label: Text(isBusy ? 'Restoring...' : 'Restore'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _MiniMeta(label: 'Category', value: item.category),
                  _MiniMeta(label: 'Price', value: _currency(item.price)),
                  _MiniMeta(
                    label: 'Available Before Archive',
                    value: item.availabilityBeforeArchive ? 'Yes' : 'No',
                  ),
                  _MiniMeta(
                    label: 'Date Archived',
                    value: _formatAdminDateTime(item.dateArchived),
                  ),
                  _MiniMeta(label: 'Archived By', value: item.archivedBy),
                ],
              ),
              const SizedBox(height: 14),
              _ArchiveReasonBanner(reason: item.reasonArchived),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchiveStaffRow extends StatelessWidget {
  const _ArchiveStaffRow({
    required this.user,
    required this.isBusy,
    required this.onViewDetails,
    required this.onRestore,
  });

  final AdminArchivedStaffUser user;
  final bool isBusy;
  final VoidCallback onViewDetails;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isBusy ? 0.72 : 1,
      child: IgnorePointer(
        ignoring: isBusy,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0x14F5EDE0))),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 14,
                runSpacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.staffName,
                        style: const TextStyle(
                          color: Color(0xFFF5EDE0),
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        user.email,
                        style: const TextStyle(
                          color: Color(0xB3F5EDE0),
                          fontSize: 14.5,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onViewDetails,
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('View Details'),
                      ),
                      FilledButton.icon(
                        onPressed: onRestore,
                        icon: const Icon(
                          Icons.person_add_alt_1_rounded,
                          size: 18,
                        ),
                        label: Text(isBusy ? 'Restoring...' : 'Restore'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _MiniMeta(label: 'Role', value: user.role),
                  _MiniMeta(
                    label: 'Last Active',
                    value: _formatAdminDateTime(user.lastActiveDate),
                  ),
                  _MiniMeta(
                    label: 'Date Archived',
                    value: _formatAdminDateTime(user.dateArchived),
                  ),
                  _MiniMeta(label: 'Archived By', value: user.archivedBy),
                ],
              ),
              const SizedBox(height: 14),
              _ArchiveReasonBanner(reason: user.reasonArchived),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchiveReasonBanner extends StatelessWidget {
  const _ArchiveReasonBanner({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF17100C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x24D4A04A)),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            color: Color(0xCFF5EDE0),
            fontSize: 13.5,
            height: 1.5,
          ),
          children: [
            const TextSpan(
              text: 'Reason Archived: ',
              style: TextStyle(
                color: Color(0xFFF2DFC1),
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(text: reason),
          ],
        ),
      ),
    );
  }
}

class _ArchiveSimpleDetailsDialog extends StatelessWidget {
  const _ArchiveSimpleDetailsDialog({
    required this.title,
    required this.fields,
  });

  final String title;
  final List<(String, String)> fields;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1A100C),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        title,
        style: const TextStyle(
          color: Color(0xFFF7EEDF),
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final field in fields) ...[
                _DetailBlock(
                  child: _DetailLine(label: field.$1, value: field.$2),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _KioskOrderMonitoringScreen extends StatefulWidget {
  const _KioskOrderMonitoringScreen({required this.authController});

  final AuthController authController;

  @override
  State<_KioskOrderMonitoringScreen> createState() =>
      _KioskOrderMonitoringScreenState();
}

class _KioskOrderMonitoringScreenState
    extends State<_KioskOrderMonitoringScreen> {
  static const _statusOptions = [
    '',
    'pending_payment',
    'paid',
    'preparing',
    'ready_for_handoff',
    'ready_for_rider',
    'rider_ready',
    'ready',
    'out_for_delivery',
    'delivered',
    'completed',
    'cancelled',
  ];

  late Future<List<AdminOrder>> _ordersFuture;
  String _selectedStatus = '';

  @override
  void initState() {
    super.initState();
    _ordersFuture = _fetchOrders();
  }

  Future<List<AdminOrder>> _fetchOrders() {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    return widget.authController.apiService.fetchAdminKioskOrders(
      token: token,
      status: _selectedStatus,
    );
  }

  Future<void> _reload() async {
    setState(() {
      _ordersFuture = _fetchOrders();
    });

    await _ordersFuture;
  }

  Future<void> _openOrderDetails(AdminOrder order) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => _OrderDetailsDialog(
        authController: widget.authController,
        orderId: order.id,
        title: 'Kiosk Order Details',
        useKioskEndpoints: true,
      ),
    );

    if (changed == true) {
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Monitor the real kiosk queue using the shared orders table filtered to kiosk source. This screen keeps walk-in flow visible, simple, and easy to update without introducing a separate kiosk system.',
          style: TextStyle(color: Color(0xB3F5EDE0), height: 1.7),
        ),
        const SizedBox(height: 20),
        _AdminPanelCard(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _FilterDropdown(
                  label: 'Status',
                  value: _selectedStatus,
                  options: _statusOptions,
                  onChanged: (value) {
                    setState(() {
                      _selectedStatus = value;
                      _ordersFuture = _fetchOrders();
                    });
                  },
                  itemLabelBuilder: (value) =>
                      value.isEmpty ? 'All Statuses' : _formatEnumLabel(value),
                ),
                OutlinedButton.icon(
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Refresh Queue'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<AdminOrder>>(
          future: _ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            if (snapshot.hasError) {
              return _AdminPanelCard(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kiosk orders could not be loaded.',
                        style: TextStyle(
                          color: Color(0xFFF5EDE0),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        snapshot.error.toString().replaceFirst(
                          'Exception: ',
                          '',
                        ),
                        style: const TextStyle(
                          color: Color(0xB3F5EDE0),
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: _reload,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final orders = snapshot.data ?? const <AdminOrder>[];
            if (orders.isEmpty) {
              return const _AdminPanelCard(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'No kiosk orders match the current filter.',
                    style: TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
                  ),
                ),
              );
            }

            return _AdminPanelCard(
              child: Column(
                children: [
                  for (final order in orders)
                    _KioskOrderRow(
                      order: order,
                      onViewDetails: () => _openOrderDetails(order),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _OrderDetailsDialog extends StatefulWidget {
  const _OrderDetailsDialog({
    required this.authController,
    required this.orderId,
    required this.title,
    required this.useKioskEndpoints,
    this.readOnly = false,
  });

  final AuthController authController;
  final int orderId;
  final String title;
  final bool useKioskEndpoints;
  final bool readOnly;

  @override
  State<_OrderDetailsDialog> createState() => _OrderDetailsDialogState();
}

class _OrderDetailsDialogState extends State<_OrderDetailsDialog> {
  // Keep this aligned with the backend order status constants. The dropdown
  // asserts if the current value is missing from the item list.
  static const _statusOptions = [
    'pending_payment',
    'paid',
    'preparing',
    'ready_for_handoff',
    'ready_for_rider',
    'rider_ready',
    'ready',
    'out_for_delivery',
    'delivered',
    'completed',
    'cancelled',
  ];

  late Future<AdminOrder> _orderFuture;
  bool _isSaving = false;
  String? _selectedStatus;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _orderFuture = _fetchOrder();
  }

  Future<AdminOrder> _fetchOrder() async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Admin session is not available.');
    }

    final order = widget.useKioskEndpoints
        ? await widget.authController.apiService.fetchAdminKioskOrderDetails(
            token: token,
            orderId: widget.orderId,
          )
        : await widget.authController.apiService.fetchAdminOrderDetails(
            token: token,
            orderId: widget.orderId,
          );
    _selectedStatus ??= _statusOptions.contains(order.status)
        ? order.status
        : null;
    return order;
  }

  Future<void> _reload() async {
    setState(() {
      _orderFuture = _fetchOrder();
    });

    await _orderFuture;
  }

  Future<void> _saveStatus(AdminOrder order) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty || _selectedStatus == null) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (widget.useKioskEndpoints) {
        await widget.authController.apiService.updateAdminKioskOrderStatus(
          token: token,
          orderId: order.id,
          status: _selectedStatus!,
        );
      } else {
        await widget.authController.apiService.updateAdminOrderStatus(
          token: token,
          orderId: order.id,
          status: _selectedStatus!,
        );
      }

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } catch (error) {
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  Future<String?> _promptCorrectionReason({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A100C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          title,
          style: const TextStyle(
            color: Color(0xFFF7EEDF),
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: const TextStyle(color: Color(0xCCF5EDE0), height: 1.6),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLines: 4,
                minLines: 3,
                style: const TextStyle(color: Color(0xFFF8F1E7)),
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  hintText: 'Enter the reason for this correction.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.length < 5) {
                return;
              }

              Navigator.of(context).pop(reason);
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );

    controller.dispose();
    return result;
  }

  Future<void> _runAdminCorrectionAction({
    required AdminOrder order,
    required String title,
    required String message,
    required String confirmLabel,
    required Future<void> Function(String token, String reason) perform,
  }) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    final reason = await _promptCorrectionReason(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
    if (reason == null || reason.isEmpty) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await perform(token, reason);

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } catch (error) {
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1A100C),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        widget.title,
        style: const TextStyle(
          color: Color(0xFFF7EEDF),
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
      content: SizedBox(
        width: 760,
        child: FutureBuilder<AdminOrder>(
          future: _orderFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    style: const TextStyle(color: Color(0xFFF5A49A)),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              );
            }

            final order = snapshot.data!;
            final isFinalized = order.isFinalizedForAdmin;
            final canCancelOrder =
                !widget.readOnly &&
                order.status != 'cancelled' &&
                order.paymentStatus != 'paid';
            final canReversePayment =
                !widget.readOnly &&
                order.paymentStatus == 'paid' &&
                order.status != 'completed' &&
                order.status != 'delivered' &&
                order.status != 'cancelled';
            final canVoidTransaction =
                !widget.readOnly && order.paymentStatus == 'paid';

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_errorMessage != null) ...[
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Color(0xFFF5A49A)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MiniMeta(label: 'Order', value: order.orderNumber),
                      if (order.queueNumber != null)
                        _MiniMeta(
                          label: 'Queue',
                          value: order.queueNumber.toString(),
                        ),
                      _MiniMeta(
                        label: 'Source',
                        value: _formatEnumLabel(order.source),
                      ),
                      _MiniMeta(
                        label: 'Type',
                        value: _formatEnumLabel(order.orderType),
                      ),
                      _MiniMeta(
                        label: 'Payment',
                        value: _formatEnumLabel(order.paymentStatus),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (widget.readOnly || isFinalized)
                    _DetailBlock(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _DetailLine(
                                  label: 'Order Status',
                                  value: _formatEnumLabel(order.status),
                                ),
                              ),
                              Expanded(
                                child: _DetailLine(
                                  label: 'Payment Status',
                                  value: _formatEnumLabel(order.paymentStatus),
                                ),
                              ),
                            ],
                          ),
                          if (!widget.readOnly && isFinalized) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'This order is finalized and cannot be updated.',
                              style: TextStyle(
                                color: Color(0xB3F5EDE0),
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                // If the backend returns a newer status, open
                                // the dialog without selecting it so the
                                // dropdown can still render safely.
                                initialValue:
                                    _statusOptions.contains(
                                      _selectedStatus ?? order.status,
                                    )
                                    ? _selectedStatus ?? order.status
                                    : null,
                                decoration: const InputDecoration(
                                  labelText: 'Order Status',
                                ),
                                items: _statusOptions
                                    .map(
                                      (status) => DropdownMenuItem<String>(
                                        value: status,
                                        child: Text(_formatEnumLabel(status)),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() {
                                      _selectedStatus = value;
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              height: 40,
                              child: FilledButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => _saveStatus(order),
                                child: Text(
                                  _isSaving ? 'Saving...' : 'Update Status',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  const SizedBox(height: 18),
                  Text(
                    'Customer / Guest',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: const Color(0xFFF5EDE0),
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _DetailBlock(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DetailLine(
                          label: 'Registered Customer',
                          value: order.user?.name,
                        ),
                        _DetailLine(label: 'Email', value: order.user?.email),
                        _DetailLine(
                          label: 'Phone',
                          value: order.user?.phone ?? order.guestPhone,
                        ),
                        _DetailLine(
                          label: 'Guest Name',
                          value: order.guestName,
                        ),
                        _DetailLine(
                          label: 'Pickup Name',
                          value: order.pickupName,
                        ),
                        _DetailLine(
                          label: 'Delivery Address',
                          value: order.deliveryAddress,
                        ),
                        _DetailLine(label: 'Notes', value: order.notes),
                      ],
                    ),
                  ),
                  if ((order.proofOfDelivery?.photoUrl ?? '').isNotEmpty ||
                      (order.proofOfDelivery?.receiverName ?? '').isNotEmpty ||
                      (order.proofOfDelivery?.note ?? '').isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Proof of Delivery',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFFF5EDE0),
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _DetailBlock(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DetailLine(
                            label: 'Receiver',
                            value: order.proofOfDelivery?.receiverName,
                          ),
                          _DetailLine(
                            label: 'Proof Note',
                            value: order.proofOfDelivery?.note,
                          ),
                          if ((order.proofOfDelivery?.photoUrl ?? '')
                              .isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                order.proofOfDelivery!.photoUrl!,
                                height: 240,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      height: 140,
                                      alignment: Alignment.center,
                                      color: const Color(0x14120A07),
                                      child: const Text(
                                        'Proof photo unavailable',
                                        style: TextStyle(
                                          color: Color(0xB3F5EDE0),
                                        ),
                                      ),
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Line Items',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: const Color(0xFFF5EDE0),
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _DetailBlock(
                    child: Column(
                      children: [
                        for (final item in order.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.itemName,
                                        style: const TextStyle(
                                          color: Color(0xFFF5EDE0),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Qty ${item.quantity}',
                                        style: const TextStyle(
                                          color: Color(0x99F5EDE0),
                                        ),
                                      ),
                                      if (item.notes?.isNotEmpty == true)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4,
                                          ),
                                          child: Text(
                                            item.notes!,
                                            style: const TextStyle(
                                              color: Color(0xB3F5EDE0),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  _currency(item.lineTotal),
                                  style: const TextStyle(
                                    color: Color(0xFFD4A04A),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (order.payments.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Payments',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFFF5EDE0),
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _DetailBlock(
                      child: Column(
                        children: [
                          for (final payment in order.payments)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${_formatEnumLabel(payment.method)} • ${_formatEnumLabel(payment.status)}',
                                      style: const TextStyle(
                                        color: Color(0xFFF5EDE0),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _currency(payment.amount),
                                    style: const TextStyle(
                                      color: Color(0xFFD4A04A),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (canCancelOrder ||
                      canReversePayment ||
                      canVoidTransaction) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Admin Corrections',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFFF5EDE0),
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _DetailBlock(
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          if (canCancelOrder)
                            OutlinedButton.icon(
                              onPressed: _isSaving
                                  ? null
                                  : () => _runAdminCorrectionAction(
                                      order: order,
                                      title: 'Cancel Order',
                                      message:
                                          'Cancel this order as an admin-only correction. A reason is required.',
                                      confirmLabel: 'Cancel Order',
                                      perform: (token, reason) =>
                                          widget.useKioskEndpoints
                                          ? widget.authController.apiService
                                                .cancelAdminKioskOrder(
                                                  token: token,
                                                  orderId: order.id,
                                                  reason: reason,
                                                )
                                          : widget.authController.apiService
                                                .cancelAdminOrder(
                                                  token: token,
                                                  orderId: order.id,
                                                  reason: reason,
                                                ),
                                    ),
                              icon: const Icon(Icons.cancel_outlined, size: 18),
                              label: const Text('Cancel Order'),
                            ),
                          if (canReversePayment)
                            OutlinedButton.icon(
                              onPressed: _isSaving
                                  ? null
                                  : () => _runAdminCorrectionAction(
                                      order: order,
                                      title: 'Reverse Payment',
                                      message:
                                          'Reverse the recorded payment for this order. This restores it to pending payment and requires a reason.',
                                      confirmLabel: 'Reverse Payment',
                                      perform: (token, reason) =>
                                          widget.useKioskEndpoints
                                          ? widget.authController.apiService
                                                .reverseAdminKioskOrderPayment(
                                                  token: token,
                                                  orderId: order.id,
                                                  reason: reason,
                                                )
                                          : widget.authController.apiService
                                                .reverseAdminOrderPayment(
                                                  token: token,
                                                  orderId: order.id,
                                                  reason: reason,
                                                ),
                                    ),
                              icon: const Icon(Icons.undo_rounded, size: 18),
                              label: const Text('Reverse Payment'),
                            ),
                          if (canVoidTransaction)
                            OutlinedButton.icon(
                              onPressed: _isSaving
                                  ? null
                                  : () => _runAdminCorrectionAction(
                                      order: order,
                                      title: 'Void Transaction',
                                      message:
                                          'Void this paid transaction as an admin correction. This cancels the order, reverses the payment, and requires a reason.',
                                      confirmLabel: 'Void Transaction',
                                      perform: (token, reason) =>
                                          widget.useKioskEndpoints
                                          ? widget.authController.apiService
                                                .voidAdminKioskOrderTransaction(
                                                  token: token,
                                                  orderId: order.id,
                                                  reason: reason,
                                                )
                                          : widget.authController.apiService
                                                .voidAdminOrderTransaction(
                                                  token: token,
                                                  orderId: order.id,
                                                  reason: reason,
                                                ),
                                    ),
                              icon: const Icon(Icons.block_outlined, size: 18),
                              label: const Text('Void Transaction'),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  _DetailBlock(
                    child: Row(
                      children: [
                        Expanded(
                          child: _DetailLine(
                            label: 'Subtotal',
                            value: _currency(order.subtotal),
                          ),
                        ),
                        Expanded(
                          child: _DetailLine(
                            label: 'Delivery Fee',
                            value: _currency(order.deliveryFee),
                          ),
                        ),
                        Expanded(
                          child: _DetailLine(
                            label: 'Total',
                            value: _currency(order.total),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFFF0C96D),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _OrderListRow extends StatelessWidget {
  const _OrderListRow({required this.order, required this.onViewDetails});

  final AdminOrder order;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14F5EDE0))),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Wrap(
            alignment: WrapAlignment.start,
            runAlignment: WrapAlignment.start,
            runSpacing: 14,
            spacing: 18,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              SizedBox(
                width: 360,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderNumber,
                      style: const TextStyle(
                        color: Color(0xFFF5EDE0),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      [
                        if (order.queueNumber != null)
                          'Queue ${order.queueNumber}',
                        _formatEnumLabel(order.source),
                        _formatEnumLabel(order.orderType),
                        _formatDateTime(order.orderedAt),
                      ].where((part) => part.isNotEmpty).join(' • '),
                      style: const TextStyle(
                        color: Color(0xB3F5EDE0),
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _MiniMeta(
                    label: 'Status',
                    value: _formatEnumLabel(order.status),
                  ),
                  _MiniMeta(
                    label: 'Payment',
                    value: _formatEnumLabel(order.paymentStatus),
                  ),
                  _MiniMeta(label: 'Total', value: _currency(order.total)),
                  OutlinedButton.icon(
                    onPressed: onViewDetails,
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text('View Details'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KioskOrderRow extends StatelessWidget {
  const _KioskOrderRow({required this.order, required this.onViewDetails});

  final AdminOrder order;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14F5EDE0))),
      ),
      child: Wrap(
        alignment: WrapAlignment.start,
        runAlignment: WrapAlignment.start,
        runSpacing: 14,
        spacing: 18,
        crossAxisAlignment: WrapCrossAlignment.start,
        children: [
          SizedBox(
            width: 320,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.queueNumber != null
                      ? 'Queue ${order.queueNumber}'
                      : order.orderNumber,
                  style: const TextStyle(
                    color: Color(0xFFF5EDE0),
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  [
                    order.orderNumber,
                    _formatDateTime(order.orderedAt),
                  ].where((part) => part.isNotEmpty).join(' • '),
                  style: const TextStyle(color: Color(0xB3F5EDE0), height: 1.6),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MiniMeta(label: 'Status', value: _formatEnumLabel(order.status)),
              _MiniMeta(
                label: 'Payment',
                value: _formatEnumLabel(order.paymentStatus),
              ),
              _MiniMeta(label: 'Total', value: _currency(order.total)),
              OutlinedButton.icon(
                onPressed: onViewDetails,
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Open Queue Item'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _DashboardStatsStrip extends StatelessWidget {
  const _DashboardStatsStrip({required this.items});

  final List<_DashboardStatItem> items;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final stacked = width < 1080;
    final isNarrowMobile = width < 560;

    if (stacked) {
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: items
            .map(
              (item) => SizedBox(
                width: isNarrowMobile ? width - 40 : (width - 52) / 2,
                child: _DashboardMetricCard(
                  label: item.label,
                  value: item.value,
                  icon: item.icon,
                  tone: item.tone,
                  caption: item.caption,
                  emphasize: true,
                ),
              ),
            )
            .toList(growable: false),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: _AdminCoffeePalette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _AdminCoffeePalette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            Expanded(child: _DashboardStatTile(item: items[index])),
            if (index < items.length - 1)
              Container(
                width: 1,
                height: 72,
                color: _AdminCoffeePalette.border,
              ),
          ],
        ],
      ),
    );
  }
}

class _DashboardStatItem {
  const _DashboardStatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
    required this.caption,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tone;
  final String caption;
}

class _DashboardStatTile extends StatelessWidget {
  const _DashboardStatTile({required this.item});

  final _DashboardStatItem item;

  @override
  Widget build(BuildContext context) {
    final isNarrowMobile = MediaQuery.of(context).size.width < 560;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isNarrowMobile ? 14 : 16,
        isNarrowMobile ? 14 : 14,
        isNarrowMobile ? 14 : 16,
        isNarrowMobile ? 12 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: item.tone.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(item.icon, color: item.tone, size: 17),
          ),
          const SizedBox(height: 12),
          Text(
            item.label,
            style: TextStyle(
              color: _AdminCoffeePalette.textSoft,
              fontSize: isNarrowMobile ? 12.5 : 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.value,
            style: TextStyle(
              color: _AdminCoffeePalette.text,
              fontSize: isNarrowMobile ? 20 : 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.caption,
            style: TextStyle(
              color: item.tone,
              fontSize: isNarrowMobile ? 11.5 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardMetricCard extends StatelessWidget {
  const _DashboardMetricCard({
    required this.label,
    required this.value,
    this.icon = Icons.insights_outlined,
    this.tone = const Color(0xFFD4A04A),
    this.caption = '',
    this.emphasize = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tone;
  final String caption;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 720;
    final isNarrowMobile = width < 560;

    return Container(
      width: isMobile ? (isNarrowMobile ? width - 40 : (width - 52) / 2) : 208,
      decoration: BoxDecoration(
        color: emphasize
            ? tone.withValues(alpha: 0.08)
            : const Color(0x10140D0A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: emphasize
              ? tone.withValues(alpha: 0.28)
              : _AdminCoffeePalette.border,
        ),
      ),
      child: _DashboardStatTile(
        item: _DashboardStatItem(
          label: label,
          value: value,
          icon: icon,
          tone: tone,
          caption: caption,
        ),
      ),
    );
  }
}

class _DashboardSectionCard extends StatelessWidget {
  const _DashboardSectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isNarrowMobile = MediaQuery.of(context).size.width < 560;

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final stacked = trailing != null && constraints.maxWidth < 900;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            isNarrowMobile ? 4 : 6,
            isNarrowMobile ? 4 : 6,
            isNarrowMobile ? 4 : 6,
            isNarrowMobile ? 2 : 4,
          ),
          decoration: BoxDecoration(
            color: const Color(0x08140D0A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _AdminCoffeePalette.border),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isNarrowMobile ? 10 : 14,
              isNarrowMobile ? 14 : 18,
              isNarrowMobile ? 10 : 14,
              isNarrowMobile ? 12 : 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stacked) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: _AdminCoffeePalette.text,
                          fontSize: isNarrowMobile ? 18 : 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: isNarrowMobile ? 4 : 6),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: _AdminCoffeePalette.textSoft,
                          fontSize: isNarrowMobile ? 12.5 : 13,
                          height: 1.55,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      trailing!,
                    ],
                  ),
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: _AdminCoffeePalette.text,
                                fontSize: isNarrowMobile ? 18 : 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: isNarrowMobile ? 4 : 6),
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: _AdminCoffeePalette.textSoft,
                                fontSize: isNarrowMobile ? 12.5 : 13,
                                height: 1.55,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 16),
                        trailing!,
                      ],
                    ],
                  ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: _AdminCoffeePalette.border),
                const SizedBox(height: 14),
                child,
              ],
            ),
          ),
        );
      },
    );

    return onTap == null
        ? content
        : Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: content,
            ),
          );
  }
}

// ignore: unused_element
class _DashboardScrollFrame extends StatelessWidget {
  const _DashboardScrollFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Scrollbar(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(right: 4),
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _DashboardPill extends StatelessWidget {
  const _DashboardPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x12140D0A),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _AdminCoffeePalette.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _AdminCoffeePalette.textSoft,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DashboardViewAllLink extends StatelessWidget {
  const _DashboardViewAllLink({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) {
      return const SizedBox.shrink();
    }

    final text = Text(
      label,
      style: const TextStyle(
        color: _AdminCoffeePalette.accent,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );

    if (onTap == null) {
      return text;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: text,
        ),
      ),
    );
  }
}

class _DashboardMetaChip extends StatelessWidget {
  const _DashboardMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _AdminCoffeePalette.panelAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _AdminCoffeePalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: _AdminCoffeePalette.textSoft),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: _AdminCoffeePalette.textSoft,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardAutoRefreshToggle extends StatelessWidget {
  const _DashboardAutoRefreshToggle({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _AdminCoffeePalette.panelAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _AdminCoffeePalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Auto-refresh',
            style: TextStyle(
              color: _AdminCoffeePalette.textSoft,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: _AdminCoffeePalette.accent,
            activeTrackColor: _AdminCoffeePalette.accentSoft,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}

class _DashboardNotificationBell extends StatelessWidget {
  const _DashboardNotificationBell({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: _AdminCoffeePalette.panelAlt,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _AdminCoffeePalette.border),
          ),
          child: Icon(
            Icons.notifications_active_outlined,
            color: count > 0
                ? _AdminCoffeePalette.cinnamon
                : _AdminCoffeePalette.textSoft,
            size: 20,
          ),
        ),
        if (count > 0)
          Positioned(
            right: -5,
            top: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                color: _AdminCoffeePalette.berry,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _AdminCoffeePalette.borderStrong),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: _AdminCoffeePalette.text,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SystemHealthPanel extends StatelessWidget {
  const _SystemHealthPanel({required this.health});

  final AdminDashboardSystemHealth health;

  @override
  Widget build(BuildContext context) {
    final tone = switch (health.status) {
      'risk' => _AdminCoffeePalette.berry,
      'slow' => _AdminCoffeePalette.cinnamon,
      _ => _AdminCoffeePalette.sage,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.monitor_heart_outlined, size: 18, color: tone),
              const SizedBox(width: 8),
              Text(
                _formatEnumLabel(health.status),
                style: TextStyle(
                  color: tone,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            health.message,
            style: const TextStyle(
              color: _AdminCoffeePalette.text,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          for (final reason in health.reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                reason,
                style: const TextStyle(
                  color: _AdminCoffeePalette.textSoft,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardAlertBadge extends StatelessWidget {
  const _DashboardAlertBadge({
    required this.alert,
    // ignore: unused_element_parameter
    this.timestampLabel = '',
    // ignore: unused_element_parameter
    this.onDismiss,
  });

  final AdminDashboardAlert alert;
  final String timestampLabel;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final (tone, icon) = switch (alert.level) {
      'ok' ||
      'success' => (_AdminCoffeePalette.sage, Icons.check_circle_outline),
      'danger' => (_AdminCoffeePalette.berry, Icons.close_rounded),
      'info' => (const Color(0xFF7CB7FF), Icons.info_outline_rounded),
      _ => (_AdminCoffeePalette.cinnamon, Icons.warning_amber_rounded),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(icon, color: tone, size: 15),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.message,
                  style: const TextStyle(
                    color: _AdminCoffeePalette.text,
                    fontSize: 13.25,
                    fontWeight: FontWeight.w700,
                    height: 1.45,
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

class _DashboardTrendChip extends StatelessWidget {
  const _DashboardTrendChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? _AdminCoffeePalette.accentSoft
                : const Color(0x10140D0A),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? _AdminCoffeePalette.accent
                  : _AdminCoffeePalette.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? _AdminCoffeePalette.cream
                  : _AdminCoffeePalette.textSoft,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _TopProductsPanel extends StatelessWidget {
  const _TopProductsPanel({
    required this.topItems,
    required this.lowItems,
    required this.onPromote,
  });

  final List<AdminDashboardTopItem> topItems;
  final List<AdminDashboardTopItem> lowItems;
  final VoidCallback onPromote;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (topItems.isEmpty)
          const _DashboardEmptyMessage(
            message:
                'Top-selling products will populate after live sales arrive.',
          )
        else ...[
          for (var index = 0; index < topItems.length; index++) ...[
            if (index > 0)
              const Divider(height: 20, color: _AdminCoffeePalette.border),
            _TopProductActionRow(
              item: topItems[index],
              rank: index + 1,
              tone: _AdminCoffeePalette.accent,
              buttonLabel: 'Promote',
              onAction: onPromote,
            ),
          ],
        ],
        const SizedBox(height: 18),
        const Text(
          'Low-performing items',
          style: TextStyle(
            color: _AdminCoffeePalette.text,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (lowItems.isEmpty)
          const _DashboardEmptyMessage(
            message:
                'Low-performing products will appear once enough sales data is available.',
          )
        else
          Column(
            children: [
              for (var index = 0; index < lowItems.length; index++) ...[
                if (index > 0)
                  const Divider(height: 18, color: _AdminCoffeePalette.border),
                _TopProductActionRow(
                  item: lowItems[index],
                  rank: index + 1,
                  tone: _AdminCoffeePalette.walnut,
                  buttonLabel: 'Review',
                  onAction: onPromote,
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _TopProductActionRow extends StatelessWidget {
  const _TopProductActionRow({
    required this.item,
    required this.rank,
    required this.tone,
    required this.buttonLabel,
    required this.onAction,
  });

  final AdminDashboardTopItem item;
  final int rank;
  final Color tone;
  final String buttonLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tone.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              color: tone,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.itemName,
                style: const TextStyle(
                  color: _AdminCoffeePalette.text,
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${item.quantitySold} sold • ${_currency(item.totalSales)} revenue',
                style: const TextStyle(
                  color: _AdminCoffeePalette.textSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton(onPressed: onAction, child: Text(buttonLabel)),
      ],
    );
  }
}

class _OperationalInsightsPanel extends StatelessWidget {
  const _OperationalInsightsPanel({
    required this.dashboard,
    required this.analyticsReady,
    required this.analyticsMessage,
  });

  final AdminDashboard dashboard;
  final bool analyticsReady;
  final String analyticsMessage;

  @override
  Widget build(BuildContext context) {
    if (!analyticsReady) {
      return _DashboardEmptyMessage(message: analyticsMessage);
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _DashboardMetricCard(
          label: 'Peak Hour',
          value: dashboard.insights.peakHourLabel.isEmpty
              ? 'N/A'
              : dashboard.insights.peakHourLabel,
          icon: Icons.schedule_outlined,
          tone: _AdminCoffeePalette.accent,
          caption: 'Traffic concentration window',
        ),
        _DashboardMetricCard(
          label: 'Most Used Payment',
          value: dashboard.insights.mostUsedPaymentMethod.isEmpty
              ? 'N/A'
              : _compactPaymentMethodLabel(
                  dashboard.insights.mostUsedPaymentMethod,
                ),
          icon: Icons.payments_outlined,
          tone: _AdminCoffeePalette.sage,
          caption: 'Primary checkout behavior',
        ),
        _DashboardMetricCard(
          label: 'Top Customer',
          value: dashboard.insights.topCustomerName.isEmpty
              ? 'Walk-in'
              : dashboard.insights.topCustomerName,
          icon: Icons.person_outline_rounded,
          tone: _AdminCoffeePalette.mocha,
          caption: 'Highest order frequency in range',
        ),
        _DashboardMetricCard(
          label: 'Slowest Order',
          value:
              '${dashboard.insights.slowestOrderMinutes.toStringAsFixed(1)} min',
          icon: Icons.timelapse_outlined,
          tone: _AdminCoffeePalette.cinnamon,
          caption: 'Longest completion duration',
        ),
      ],
    );
  }
}

class _PerformanceMetricsPanel extends StatelessWidget {
  const _PerformanceMetricsPanel({
    required this.performance,
    required this.analyticsReady,
    required this.analyticsMessage,
  });

  final AdminDashboardPerformance performance;
  final bool analyticsReady;
  final String analyticsMessage;

  @override
  Widget build(BuildContext context) {
    if (!analyticsReady) {
      return _DashboardEmptyMessage(message: analyticsMessage);
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _DashboardMetricCard(
          label: 'Avg. Preparation Time',
          value:
              '${performance.averagePreparationMinutes.toStringAsFixed(1)} min',
          icon: Icons.local_cafe_outlined,
          tone: _AdminCoffeePalette.accent,
          caption: 'Kitchen to ready handoff',
        ),
        _DashboardMetricCard(
          label: 'Avg. Wait Time',
          value: '${performance.averageWaitMinutes.toStringAsFixed(1)} min',
          icon: Icons.hourglass_bottom_rounded,
          tone: _AdminCoffeePalette.walnut,
          caption: 'Order creation to completion',
        ),
        _DashboardMetricCard(
          label: 'Completion Rate',
          value: '${performance.orderCompletionRate.toStringAsFixed(1)}%',
          icon: Icons.task_alt_outlined,
          tone: _AdminCoffeePalette.sage,
          caption: 'Successful close-out rate',
          emphasize: performance.orderCompletionRate < 80,
        ),
      ],
    );
  }
}

class _DashboardKpiData {
  const _DashboardKpiData({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
    required this.deltaText,
    required this.deltaColor,
    required this.targetSection,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tone;
  final String deltaText;
  final Color deltaColor;
  final AdminSection targetSection;
}

class _DashboardKpiCard extends StatelessWidget {
  const _DashboardKpiCard({required this.data, this.onTap});

  final _DashboardKpiData data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const compactMinHeight = 118.0;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(data.icon, color: data.tone, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            data.label,
            style: const TextStyle(
              color: _AdminCoffeePalette.textSoft,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: Text(
              data.value,
              key: ValueKey(data.value),
              style: const TextStyle(
                color: _AdminCoffeePalette.text,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.deltaText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: data.deltaColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ],
      ),
    );

    return Container(
      constraints: const BoxConstraints(minHeight: compactMinHeight),
      decoration: BoxDecoration(
        color: const Color(0x10140D0A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _AdminCoffeePalette.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}

class _SalesTrendChart extends StatelessWidget {
  const _SalesTrendChart({required this.points});

  final List<AdminDashboardSalesPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const _PlaceholderSalesTrend();
    }

    final maxValue = points.fold<double>(0, (current, point) {
      final localMax = math.max(point.totalSales, point.comparisonSales);
      return localMax > current ? localMax : current;
    });

    if (maxValue <= 0) {
      return const _PlaceholderSalesTrend();
    }

    final maxY = maxValue * 1.2;
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY <= 0 ? 1 : maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: _AdminCoffeePalette.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 52,
              interval: maxY / 4,
              getTitlesWidget: (value, meta) => Text(
                _shortCurrency(value),
                style: const TextStyle(
                  color: _AdminCoffeePalette.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    points[index].label,
                    style: const TextStyle(
                      color: _AdminCoffeePalette.textSoft,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipRoundedRadius: 14,
            getTooltipColor: (_) => _AdminCoffeePalette.cardDeep,
            getTooltipItems: (spots) => spots
                .map(
                  (spot) => LineTooltipItem(
                    '${points[spot.x.toInt()].label}\n${_currency(spot.y)}',
                    const TextStyle(
                      color: _AdminCoffeePalette.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            isCurved: true,
            color: _AdminCoffeePalette.accent,
            barWidth: 3,
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _AdminCoffeePalette.accent.withValues(alpha: 0.30),
                  _AdminCoffeePalette.accent.withValues(alpha: 0.02),
                ],
              ),
            ),
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) =>
                  FlDotCirclePainter(
                    radius: 3.5,
                    color: _AdminCoffeePalette.accent,
                    strokeWidth: 1.5,
                    strokeColor: _AdminCoffeePalette.text,
                  ),
            ),
            spots: [
              for (var index = 0; index < points.length; index++)
                FlSpot(index.toDouble(), points[index].totalSales),
            ],
          ),
          LineChartBarData(
            isCurved: true,
            color: _AdminCoffeePalette.textMuted,
            barWidth: 2,
            dashArray: const [8, 6],
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: false),
            spots: [
              for (var index = 0; index < points.length; index++)
                FlSpot(index.toDouble(), points[index].comparisonSales),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardLoadingView extends StatelessWidget {
  const _DashboardLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DashboardSectionSkeleton(lines: 2, height: 88),
        SizedBox(height: 20),
        _DashboardSectionSkeleton(lines: 4, height: 184),
        SizedBox(height: 20),
        _DashboardSectionSkeleton(lines: 6, height: 300),
      ],
    );
  }
}

class _DashboardErrorCard extends StatelessWidget {
  const _DashboardErrorCard({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0x14A83D32),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x66A83D32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: _AdminCoffeePalette.berry,
                size: 18,
              ),
              SizedBox(width: 10),
              Text(
                'Dashboard unavailable',
                style: TextStyle(
                  color: _AdminCoffeePalette.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              color: _AdminCoffeePalette.textSoft,
              height: 1.6,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _SectionInlineError extends StatelessWidget {
  const _SectionInlineError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x10140D0A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x55A83D32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: _AdminCoffeePalette.berry,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _AdminCoffeePalette.textSoft,
                height: 1.55,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _DashboardSectionSkeleton extends StatefulWidget {
  const _DashboardSectionSkeleton({this.lines = 4, this.height});

  final int lines;
  final double? height;

  @override
  State<_DashboardSectionSkeleton> createState() =>
      _DashboardSectionSkeletonState();
}

class _DashboardSectionSkeletonState extends State<_DashboardSectionSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lineCount = widget.lines.clamp(1, 12);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final alpha = 0.10 + (_controller.value * 0.10);
        final fill = _AdminCoffeePalette.panelAlt.withValues(alpha: alpha);
        return SizedBox(
          height: widget.height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < lineCount; index++) ...[
                Container(
                  height: 16,
                  width: index == lineCount - 1
                      ? math.max(120, 280 - (index * 18)).toDouble()
                      : double.infinity,
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                if (index < lineCount - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DashboardKpiGrid extends StatelessWidget {
  const _DashboardKpiGrid({
    required this.summary,
    required this.statusSummary,
    required this.onNavigateToSection,
  });

  final AdminDashboardSummary summary;
  final List<AdminDashboardCountItem> statusSummary;
  final ValueChanged<AdminSection> onNavigateToSection;

  @override
  Widget build(BuildContext context) {
    final percent = summary.salesComparisonPercentage;
    final trendUp = percent >= 0;
    final trendColor = trendUp
        ? _AdminCoffeePalette.sage
        : _AdminCoffeePalette.berry;
    final queueTone = summary.pendingOrdersCount > 10
        ? _AdminCoffeePalette.berry
        : summary.pendingOrdersCount > 5
        ? _AdminCoffeePalette.cinnamon
        : _AdminCoffeePalette.accent;
    final totalOrders = statusSummary.isEmpty
        ? summary.completedOrdersCount + summary.pendingOrdersCount
        : statusSummary.fold<int>(0, (sum, item) => sum + item.total);

    final items = [
      _DashboardKpiData(
        label: 'Total Revenue',
        value: _currency(summary.totalSalesToday),
        icon: Icons.payments_outlined,
        tone: _AdminCoffeePalette.accent,
        deltaText:
            '${trendUp ? '▲' : '▼'} ${percent.abs().toStringAsFixed(1)}% vs yesterday',
        deltaColor: trendColor,
        targetSection: AdminSection.reports,
      ),
      _DashboardKpiData(
        label: 'Total Orders',
        value: '$totalOrders',
        icon: Icons.receipt_long_outlined,
        tone: _AdminCoffeePalette.mocha,
        deltaText:
            '${summary.completedOrdersCount} completed · ${summary.pendingOrdersCount} pending',
        deltaColor: _AdminCoffeePalette.textSoft,
        targetSection: AdminSection.orders,
      ),
      _DashboardKpiData(
        label: 'Pending Orders',
        value: '${summary.pendingOrdersCount}',
        icon: Icons.pending_actions_outlined,
        tone: queueTone,
        deltaText: summary.pendingOrdersCount > 10
            ? 'Queue pressure is critical'
            : summary.pendingOrdersCount > 5
            ? 'Queue pressure is elevated'
            : 'Queue is operating normally',
        deltaColor: queueTone,
        targetSection: AdminSection.orders,
      ),
      _DashboardKpiData(
        label: 'Avg Ticket',
        value: _currency(summary.averageOrderValueToday),
        icon: Icons.local_offer_outlined,
        tone: _AdminCoffeePalette.sage,
        deltaText: 'Average spend per order',
        deltaColor: _AdminCoffeePalette.textSoft,
        targetSection: AdminSection.orders,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1200
            ? 4
            : width >= 768
            ? 2
            : 1;
        final itemWidth = ((width - ((columns - 1) * 14)) / columns).clamp(
          220.0,
          420.0,
        );

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final item in items)
              SizedBox(
                width: itemWidth,
                child: _DashboardKpiCard(
                  data: item,
                  onTap: () => onNavigateToSection(item.targetSection),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ignore: unused_element
class _SalesLineChartPainter extends CustomPainter {
  const _SalesLineChartPainter({required this.points});

  final List<AdminDashboardSalesPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) {
      return;
    }

    final maxValue = points.fold<double>(0, (current, point) {
      final localMax = math.max(point.totalSales, point.comparisonSales);
      return localMax > current ? localMax : current;
    });
    if (maxValue <= 0 || points.length < 2) {
      return;
    }

    final chartHeight = size.height - 12;
    final dxStep = size.width / (points.length - 1);
    final comparisonPath = Path();
    final path = Path();
    final areaPath = Path();
    final pointOffsets = <Offset>[];
    final comparisonOffsets = <Offset>[];

    for (var index = 0; index < points.length; index++) {
      final point = points[index];
      final x = dxStep * index;
      final y =
          chartHeight - ((point.totalSales / maxValue) * (chartHeight - 12));
      final comparisonY =
          chartHeight -
          ((point.comparisonSales / maxValue) * (chartHeight - 12));
      final offset = Offset(x, y);
      final comparisonOffset = Offset(x, comparisonY);
      pointOffsets.add(offset);
      comparisonOffsets.add(comparisonOffset);

      if (index == 0) {
        path.moveTo(offset.dx, offset.dy);
        comparisonPath.moveTo(comparisonOffset.dx, comparisonOffset.dy);
        areaPath.moveTo(offset.dx, chartHeight);
        areaPath.lineTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
        comparisonPath.lineTo(comparisonOffset.dx, comparisonOffset.dy);
        areaPath.lineTo(offset.dx, offset.dy);
      }
    }

    areaPath
      ..lineTo(pointOffsets.last.dx, chartHeight)
      ..close();

    final areaPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x55D9A46A), Color(0x00D9A46A)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, chartHeight))
      ..style = PaintingStyle.fill;
    canvas.drawPath(areaPath, areaPaint);

    final comparisonPaint = Paint()
      ..color = const Color(0x66F5EDE0)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(comparisonPath, comparisonPaint);

    final linePaint = Paint()
      ..color = _AdminCoffeePalette.accent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    final pointPaint = Paint()
      ..color = _AdminCoffeePalette.accent
      ..style = PaintingStyle.fill;
    final haloPaint = Paint()
      ..color = const Color(0x45D9A46A)
      ..style = PaintingStyle.fill;

    for (final offset in pointOffsets) {
      canvas.drawCircle(offset, 7, haloPaint);
      canvas.drawCircle(offset, 4, pointPaint);
      canvas.drawCircle(
        offset,
        2,
        Paint()
          ..color = _AdminCoffeePalette.cream
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SalesLineChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _PlaceholderSalesTrend extends StatelessWidget {
  const _PlaceholderSalesTrend();

  static const List<double> _values = [
    1800,
    3200,
    5100,
    6000,
    4300,
    5800,
    5200,
  ];
  static const List<String> _labels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final maxValue = _values.reduce(math.max);
    final steps = 4;
    final yValues = List<double>.generate(
      steps + 1,
      (index) => (maxValue / steps) * (steps - index),
    );

    return Opacity(
      opacity: 0.5,
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final value in yValues)
                        Text(
                          _shortCurrency(value),
                          style: const TextStyle(
                            color: Color(0xB3F5EDE0),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Stack(
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          steps + 1,
                          (_) => Container(
                            height: 1,
                            color: const Color(0x14F5EDE0),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _PlaceholderSalesLinePainter(
                            values: _values,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 60),
            child: Row(
              children: [
                for (final label in _labels)
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xD6F5EDE0),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Waiting for live sales data',
              style: TextStyle(
                color: Color(0xB3F5EDE0),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderSalesLinePainter extends CustomPainter {
  const _PlaceholderSalesLinePainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final maxValue = values.reduce(math.max);
    final chartHeight = size.height - 12;
    final dxStep = size.width / (values.length - 1);
    final path = Path();
    final areaPath = Path();
    final pointOffsets = <Offset>[];

    for (var index = 0; index < values.length; index++) {
      final x = dxStep * index;
      final y = chartHeight - ((values[index] / maxValue) * (chartHeight - 12));
      final offset = Offset(x, y);
      pointOffsets.add(offset);

      if (index == 0) {
        path.moveTo(offset.dx, offset.dy);
        areaPath.moveTo(offset.dx, chartHeight);
        areaPath.lineTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
        areaPath.lineTo(offset.dx, offset.dy);
      }
    }

    areaPath
      ..lineTo(pointOffsets.last.dx, chartHeight)
      ..close();

    final areaPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x28D4A04A), Color(0x00D4A04A)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, chartHeight))
      ..style = PaintingStyle.fill;
    canvas.drawPath(areaPath, areaPaint);

    final linePaint = Paint()
      ..color = const Color(0x80D4A04A)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    final pointPaint = Paint()
      ..color = const Color(0x80D4A04A)
      ..style = PaintingStyle.fill;
    for (final offset in pointOffsets) {
      canvas.drawCircle(offset, 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PlaceholderSalesLinePainter oldDelegate) {
    return false;
  }
}

class _PlaceholderPaymentMethodPanel extends StatelessWidget {
  const _PlaceholderPaymentMethodPanel();

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFFD4A04A),
      Color(0xFF63B96A),
      Color(0xFFA57AD8),
      Color(0xFF6B88F7),
    ];
    const labels = ['Cash', 'GCash', 'Card', 'Other'];
    const values = ['--', '--', '--', '--'];

    return Opacity(
      opacity: 0.55,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: _DonutChart(
              totalLabel: '₱ 0.00',
              subtitle: 'Waiting',
              segments: const [
                _DonutSegment(color: Color(0xFFD4A04A), value: 48),
                _DonutSegment(color: Color(0xFF63B96A), value: 28),
                _DonutSegment(color: Color(0xFFA57AD8), value: 16),
                _DonutSegment(color: Color(0xFF6B88F7), value: 8),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 4,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < labels.length; index++) ...[
                  if (index > 0) const SizedBox(height: 12),
                  _LegendValueRow(
                    color: colors[index],
                    label: labels[index],
                    value: values[index],
                  ),
                ],
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Waiting for live payment split',
                    style: TextStyle(
                      color: Color(0xB3F5EDE0),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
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

class _PlaceholderStatusSummaryPanel extends StatelessWidget {
  const _PlaceholderStatusSummaryPanel();

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFF63B96A),
      Color(0xFFF0A14A),
      Color(0xFF6B88F7),
      Color(0xFFE06459),
    ];
    const labels = ['Completed', 'Preparing', 'Pending', 'Cancelled'];
    const values = ['--', '--', '--', '--'];

    return Opacity(
      opacity: 0.55,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: _DonutChart(
              totalLabel: '0',
              subtitle: 'Waiting',
              segments: const [
                _DonutSegment(color: Color(0xFF63B96A), value: 62),
                _DonutSegment(color: Color(0xFFF0A14A), value: 18),
                _DonutSegment(color: Color(0xFF6B88F7), value: 12),
                _DonutSegment(color: Color(0xFFE06459), value: 8),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 4,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < labels.length; index++) ...[
                  if (index > 0) const SizedBox(height: 12),
                  _LegendValueRow(
                    color: colors[index],
                    label: labels[index],
                    value: values[index],
                  ),
                ],
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Waiting for live order status data',
                    style: TextStyle(
                      color: Color(0xB3F5EDE0),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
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

// ignore: unused_element
class _PlaceholderTopSellingList extends StatelessWidget {
  const _PlaceholderTopSellingList();

  @override
  Widget build(BuildContext context) {
    const placeholderItems = [
      ('Best Seller', 'Waiting for orders', '₱ --'),
      ('Seasonal Pick', 'No sales yet', '₱ --'),
      ('Cafe Favorite', 'No sales yet', '₱ --'),
      ('Sweet Treat', 'No sales yet', '₱ --'),
      ('Quick Bite', 'No sales yet', '₱ --'),
    ];

    return Opacity(
      opacity: 0.5,
      child: Column(
        children: [
          for (var index = 0; index < placeholderItems.length; index++) ...[
            if (index > 0)
              const Divider(height: 18, color: _AdminCoffeePalette.border),
            _TopSellingPlaceholderRow(
              rank: index + 1,
              title: placeholderItems[index].$1,
              subtitle: placeholderItems[index].$2,
              value: placeholderItems[index].$3,
            ),
          ],
        ],
      ),
    );
  }
}

class _TopSellingPlaceholderRow extends StatelessWidget {
  const _TopSellingPlaceholderRow({
    required this.rank,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final int rank;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: _AdminCoffeePalette.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$rank',
            style: const TextStyle(
              color: _AdminCoffeePalette.accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_AdminCoffeePalette.mocha, _AdminCoffeePalette.cardDeep],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _AdminCoffeePalette.border),
          ),
          child: const Icon(
            Icons.local_cafe_rounded,
            color: _AdminCoffeePalette.cream,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _AdminCoffeePalette.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _AdminCoffeePalette.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(
            color: _AdminCoffeePalette.text,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ignore: unused_element
class _TopSellingItemsList extends StatelessWidget {
  const _TopSellingItemsList({required this.items});

  final List<AdminDashboardTopItem> items;

  @override
  Widget build(BuildContext context) {
    final isNarrowMobile = MediaQuery.of(context).size.width < 560;
    final realCount = items.length;
    final displayCount = math.max(4, realCount);

    return Column(
      children: [
        for (var index = 0; index < displayCount; index++) ...[
          if (index > 0)
            Divider(
              height: isNarrowMobile ? 8 : 10,
              color: _AdminCoffeePalette.border,
            ),
          if (index < realCount)
            _TopSellingListRow(rank: index + 1, item: items[index])
          else
            _TopSellingPlaceholderRow(
              rank: index + 1,
              title: 'Waiting for item sales',
              subtitle: 'No weekly sales yet',
              value: '₱ --',
            ),
        ],
      ],
    );
  }
}

class _TopSellingListRow extends StatelessWidget {
  const _TopSellingListRow({required this.rank, required this.item});

  final int rank;
  final AdminDashboardTopItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: rank <= 3
                ? _AdminCoffeePalette.accentSoft
                : const Color(0x241C120E),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              color: rank <= 3
                  ? _AdminCoffeePalette.accent
                  : _AdminCoffeePalette.textSoft,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_AdminCoffeePalette.mocha, _AdminCoffeePalette.cardDeep],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _AdminCoffeePalette.border),
          ),
          child: const Icon(
            Icons.local_cafe_rounded,
            color: _AdminCoffeePalette.cream,
            size: 17,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.itemName,
                style: const TextStyle(
                  color: _AdminCoffeePalette.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '${item.quantitySold} cups/items sold',
                style: const TextStyle(
                  color: _AdminCoffeePalette.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 68,
          child: Text(
            _currency(item.totalSales),
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: _AdminCoffeePalette.text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _PaymentMethodPanel extends StatelessWidget {
  const _PaymentMethodPanel({
    required this.items,
    required this.totalSales,
    required this.note,
  });

  final List<AdminDashboardPaymentItem> items;
  final double totalSales;
  final String note;
  static const List<Color> _colors = [
    _AdminCoffeePalette.accent,
    _AdminCoffeePalette.sage,
    _AdminCoffeePalette.walnut,
    _AdminCoffeePalette.cinnamon,
  ];

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const _PlaceholderPaymentMethodPanel();
    }

    final maxTotal = items.fold<double>(
      0,
      (current, item) => item.total > current ? item.total : current,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total paid sales ${_currency(totalSales)}',
          style: const TextStyle(
            color: _AdminCoffeePalette.text,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (note.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            note,
            style: const TextStyle(
              color: _AdminCoffeePalette.textSoft,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 14),
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0) const SizedBox(height: 14),
          _PaymentBreakdownBar(
            color: _colors[index % _colors.length],
            label: _compactPaymentMethodLabel(items[index].method),
            total: items[index].total,
            percentage: items[index].sharePercentage,
            maxTotal: maxTotal <= 0 ? 1 : maxTotal,
          ),
        ],
      ],
    );
  }
}

class _PaymentBreakdownBar extends StatelessWidget {
  const _PaymentBreakdownBar({
    required this.color,
    required this.label,
    required this.total,
    required this.percentage,
    required this.maxTotal,
  });

  final Color color;
  final String label;
  final double total;
  final double percentage;
  final double maxTotal;

  @override
  Widget build(BuildContext context) {
    final fill = maxTotal <= 0 ? 0.0 : (total / maxTotal).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _AdminCoffeePalette.text,
                  fontSize: 13.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${_currency(total)} • ${percentage.toStringAsFixed(1)}%',
              style: const TextStyle(
                color: _AdminCoffeePalette.textSoft,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: fill,
            minHeight: 7,
            backgroundColor: const Color(0x22140D0A),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _RevenueGoalPanel extends StatelessWidget {
  const _RevenueGoalPanel({
    required this.goal,
    // ignore: unused_element_parameter
    this.performance,
  });

  final AdminDashboardRevenueGoal goal;
  final AdminDashboardPerformance? performance;

  @override
  Widget build(BuildContext context) {
    if (!goal.ready) {
      return _DashboardEmptyMessage(message: goal.basisLabel);
    }

    final ratio = (goal.progressPercentage / 100).clamp(0.0, 1.0);
    final ringColor = goal.progressPercentage >= 80
        ? _AdminCoffeePalette.sage
        : goal.progressPercentage < 45
        ? _AdminCoffeePalette.berry
        : _AdminCoffeePalette.accent;
    final avgPerHour =
        performance == null || performance!.averageWaitMinutes <= 0
        ? 0.0
        : goal.actual / math.max(1, 12);
    final projectedEod = goal.target <= 0
        ? goal.actual
        : math.max(goal.actual, goal.actual / math.max(ratio, 0.25));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: SizedBox(
            width: 188,
            height: 188,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: ratio,
                    strokeWidth: 12,
                    backgroundColor: const Color(0x22140D0A),
                    valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _currency(goal.actual),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _AdminCoffeePalette.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'of ${_currency(goal.target)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _AdminCoffeePalette.textSoft,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            '${goal.progressPercentage.toStringAsFixed(1)}% of daily goal reached',
            style: TextStyle(
              color: ringColor,
              fontSize: 12.8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          goal.basisLabel,
          style: const TextStyle(
            color: _AdminCoffeePalette.textSoft,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _MiniMeta(
                label: 'Avg / Hour',
                value: _currency(avgPerHour),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniMeta(
                label: 'Projected EOD',
                value: _currency(projectedEod),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActivityFeedPanel extends StatelessWidget {
  const _ActivityFeedPanel({required this.items});

  final List<AdminDashboardActivityItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const _DashboardEmptyMessage(message: 'No activity yet');
    }

    return Column(
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0)
            const Divider(height: 18, color: _AdminCoffeePalette.border),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _AdminCoffeePalette.accentSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Icon(
                  Icons.bolt_outlined,
                  size: 15,
                  color: _AdminCoffeePalette.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      items[index].message,
                      style: const TextStyle(
                        color: _AdminCoffeePalette.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${items[index].actorName} • ${_formatDateTime(items[index].createdAt)}',
                      style: const TextStyle(
                        color: _AdminCoffeePalette.textSoft,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ignore: unused_element
class _StatusSummaryPanel extends StatelessWidget {
  const _StatusSummaryPanel({required this.items});

  final List<AdminDashboardCountItem> items;
  static const List<Color> _colors = [
    _AdminCoffeePalette.sage,
    _AdminCoffeePalette.accent,
    _AdminCoffeePalette.walnut,
    _AdminCoffeePalette.cinnamon,
    _AdminCoffeePalette.mocha,
  ];

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const _PlaceholderStatusSummaryPanel();
    }

    final total = items.fold<int>(0, (sum, item) => sum + item.total);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 5,
          child: _DonutChart(
            totalLabel: '$total',
            subtitle: 'Total',
            segments: [
              for (var index = 0; index < items.length; index++)
                _DonutSegment(
                  color: _colors[index % _colors.length],
                  value: total <= 0 ? 0 : (items[index].total / total) * 100,
                ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 4,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0) const SizedBox(height: 12),
                _LegendValueRow(
                  color: _colors[index % _colors.length],
                  label: _formatEnumLabel(items[index].key),
                  value:
                      '${items[index].total} (${total <= 0 ? '0.0' : ((items[index].total / total) * 100).toStringAsFixed(1)}%)',
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendValueRow extends StatelessWidget {
  const _LegendValueRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(
          width: 52,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _AdminCoffeePalette.text,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _AdminCoffeePalette.textSoft,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _DonutChart extends StatelessWidget {
  const _DonutChart({
    required this.totalLabel,
    required this.subtitle,
    required this.segments,
  });

  final String totalLabel;
  final String subtitle;
  final List<_DonutSegment> segments;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      height: 170,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(170),
            painter: _DonutPainter(segments: segments),
          ),
          Container(
            width: 98,
            height: 98,
            decoration: const BoxDecoration(
              color: _AdminCoffeePalette.cardDeep,
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  totalLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _AdminCoffeePalette.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _AdminCoffeePalette.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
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

class _DonutSegment {
  const _DonutSegment({required this.color, required this.value});

  final Color color;
  final double value;
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.segments});

  final List<_DonutSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.18;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: radius,
    );

    final backgroundPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = _AdminCoffeePalette.border;
    canvas.drawArc(rect, 0, math.pi * 2, false, backgroundPaint);

    final total = segments.fold<double>(
      0,
      (sum, segment) => sum + segment.value,
    );
    if (total <= 0) {
      return;
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    var startAngle = -math.pi / 2;
    for (final segment in segments) {
      final sweepAngle = (segment.value / total) * math.pi * 2;
      paint.color = segment.color;
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.segments != segments;
  }
}

class _DashboardEmptyMessage extends StatelessWidget {
  const _DashboardEmptyMessage({
    required this.message,
    // ignore: unused_element_parameter
    this.title,
    // ignore: unused_element_parameter
    this.icon = Icons.insert_chart_outlined_rounded,
  });

  final String message;
  final String? title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isNarrowMobile = MediaQuery.of(context).size.width < 560;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isNarrowMobile ? 18 : 20),
      decoration: BoxDecoration(
        color: const Color(0x10140D0A),
        borderRadius: BorderRadius.circular(isNarrowMobile ? 16 : 18),
        border: Border.all(color: _AdminCoffeePalette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _AdminCoffeePalette.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: _AdminCoffeePalette.accent, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      color: _AdminCoffeePalette.text,
                      fontSize: isNarrowMobile ? 14 : 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  message,
                  style: TextStyle(
                    color: _AdminCoffeePalette.textSoft,
                    fontSize: isNarrowMobile ? 13 : 14,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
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

class _RecentOrdersTableHeader extends StatelessWidget {
  const _RecentOrdersTableHeader();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return const SizedBox.shrink();
        }

        return Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: _AdminCoffeePalette.border),
            ),
          ),
          child: const Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'ORDER ID',
                  style: TextStyle(
                    color: _AdminCoffeePalette.textSoft,
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  'CUSTOMER',
                  style: TextStyle(
                    color: _AdminCoffeePalette.textSoft,
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'TYPE',
                  style: TextStyle(
                    color: _AdminCoffeePalette.textSoft,
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'TOTAL',
                  style: TextStyle(
                    color: _AdminCoffeePalette.textSoft,
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'STATUS',
                  style: TextStyle(
                    color: _AdminCoffeePalette.textSoft,
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(
                width: 96,
                child: Text(
                  'TIME',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: _AdminCoffeePalette.textSoft,
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DashboardRecentOrderRow extends StatelessWidget {
  const _DashboardRecentOrderRow({
    required this.order,
    required this.onViewDetails,
  });

  final AdminOrder order;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onViewDetails,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: _AdminCoffeePalette.border),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderNumber,
                      style: const TextStyle(
                        color: _AdminCoffeePalette.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      order.displayCustomerName,
                      style: const TextStyle(
                        color: _AdminCoffeePalette.textSoft,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        _formatEnumLabel(
                          order.fulfillmentType ?? order.orderType,
                        ),
                        _formatDateTime(order.orderedAt),
                      ].where((part) => part.isNotEmpty).join(' | '),
                      style: const TextStyle(
                        color: _AdminCoffeePalette.textMuted,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _MiniMeta(
                          label: 'Total',
                          value: _currency(order.total),
                        ),
                        _MiniMeta(
                          label: 'Status',
                          value: _formatEnumLabel(order.status),
                        ),
                        OutlinedButton.icon(
                          onPressed: onViewDetails,
                          icon: const Icon(
                            Icons.receipt_long_outlined,
                            size: 18,
                          ),
                          label: const Text('View Details'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onViewDetails,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: _AdminCoffeePalette.border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      order.orderNumber,
                      style: const TextStyle(
                        color: _AdminCoffeePalette.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text(
                      order.displayCustomerName,
                      style: const TextStyle(
                        color: _AdminCoffeePalette.textSoft,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _formatEnumLabel(
                        order.fulfillmentType ?? order.orderType,
                      ),
                      style: const TextStyle(
                        color: _AdminCoffeePalette.textSoft,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _currency(order.total),
                      style: const TextStyle(
                        color: _AdminCoffeePalette.text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: _DashboardOrderStatusPill(
                      label: _formatEnumLabel(order.status),
                    ),
                  ),
                  SizedBox(
                    width: 96,
                    child: Text(
                      _timeOnly(order.orderedAt),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: _AdminCoffeePalette.textSoft,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DashboardOrderStatusPill extends StatelessWidget {
  const _DashboardOrderStatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final lower = label.toLowerCase();
    Color background = const Color(0x339B633A);
    Color foreground = _AdminCoffeePalette.cream;

    if (lower.contains('complete')) {
      background = const Color(0x338EAD84);
      foreground = _AdminCoffeePalette.sage;
    } else if (lower.contains('prepar') || lower.contains('paid')) {
      background = const Color(0x336B88F7);
      foreground = const Color(0xFF9EB7FF);
    } else if (lower.contains('pending')) {
      background = const Color(0x33F0A14A);
      foreground = _AdminCoffeePalette.cinnamon;
    } else if (lower.contains('ready')) {
      background = const Color(0x338EAD84);
      foreground = _AdminCoffeePalette.sage;
    } else if (lower.contains('cancel')) {
      background = const Color(0x33E18274);
      foreground = _AdminCoffeePalette.berry;
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: foreground,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    required this.itemLabelBuilder,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final String Function(String value) itemLabelBuilder;

  @override
  Widget build(BuildContext context) {
    final safeOptions = options
        .where((option) => option.trim().isNotEmpty)
        .toList(growable: false);
    final normalizedOptions = safeOptions.isEmpty ? const ['all'] : safeOptions;
    final safeValue = normalizedOptions.contains(value)
        ? value
        : normalizedOptions.first;

    return SizedBox(
      width: 250,
      child: DropdownButtonFormField<String>(
        key: ValueKey('$label|$safeValue|${normalizedOptions.join(",")}'),
        initialValue: safeValue,
        isExpanded: true,
        dropdownColor: const Color(0xFF211611),
        style: const TextStyle(
          color: Color(0xFFF8F1E7),
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
        iconEnabledColor: const Color(0xFFD4A04A),
        borderRadius: BorderRadius.circular(18),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFF1A120E),
          labelStyle: const TextStyle(
            color: Color(0xD9F5EDE0),
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          floatingLabelStyle: const TextStyle(
            color: Color(0xFFF3E5CF),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0x30F5EDE0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0x99D4A04A), width: 1.25),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFC96D63)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE08B80), width: 1.25),
          ),
        ),
        selectedItemBuilder: (context) => normalizedOptions
            .map(
              (option) => Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  itemLabelBuilder(option).trim().isEmpty
                      ? 'Not Set'
                      : itemLabelBuilder(option),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFF8F1E7),
                    fontSize: 14.25,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
            .toList(),
        items: normalizedOptions
            .map(
              (option) => DropdownMenuItem<String>(
                value: option,
                child: Text(
                  itemLabelBuilder(option).trim().isEmpty
                      ? 'Not Set'
                      : itemLabelBuilder(option),
                  maxLines: 1,
                  style: const TextStyle(
                    color: Color(0xFFF8F1E7),
                    fontSize: 14.25,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (next) => onChanged(next ?? ''),
      ),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0x2617130F),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x2CF5EDE0)),
      ),
      child: child,
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xEAF5EDE0),
              fontSize: 12,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value?.isNotEmpty == true ? value! : 'Not provided',
            style: const TextStyle(
              color: Color(0xFFFDF5EA),
              fontSize: 15,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatEnumLabel(String? value) {
  if (value == null || value.isEmpty) {
    return '';
  }

  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _compactPaymentMethodLabel(String? value) {
  final normalized = value?.trim().toLowerCase();

  return switch (normalized) {
    'cash' => 'Cash',
    'gcash' => 'GCash',
    'card' => 'Card',
    'other' => 'Other',
    _ => _formatEnumLabel(value),
  };
}

String _currency(double value) => '₱ ${value.toStringAsFixed(2)}';

String _shortCurrency(double value) {
  if (value >= 1000) {
    return '₱ ${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1)}K';
  }

  return '₱ ${value.toStringAsFixed(0)}';
}

String _formatAdminDate(DateTime value) {
  const months = [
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
  ];
  final local = value.toLocal();
  return '${months[local.month - 1]} ${local.day}, ${local.year}';
}

String _formatAdminDateTime(DateTime? value) {
  if (value == null) {
    return 'Not recorded';
  }

  final local = value.toLocal();
  final hour = local.hour == 0
      ? 12
      : local.hour > 12
      ? local.hour - 12
      : local.hour;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';

  return '${_formatAdminDate(local)} • $hour:$minute $period';
}

String _dateOnly(DateTime value) {
  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

String _formatDateTime(DateTime? value) {
  if (value == null) {
    return '';
  }

  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.year}-$month-$day $hour:$minute';
}

String _timeOnly(DateTime? value) {
  if (value == null) {
    return '';
  }

  final local = value.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '${hour.toString().padLeft(2, '0')}:$minute $period';
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({required this.authController, this.category});

  final AuthController authController;
  final AdminCategory? category;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _StaffUserDialog extends StatefulWidget {
  const _StaffUserDialog({
    required this.authController,
    required this.roles,
    this.user,
  });

  final AuthController authController;
  final List<RoleInfo> roles;
  final AdminStaffUser? user;

  @override
  State<_StaffUserDialog> createState() => _StaffUserDialogState();
}

class _StaffUserDialogState extends State<_StaffUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _passwordController;
  late String _selectedRoleSlug;
  late bool _isActive;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.user != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user?.name ?? '');
    _emailController = TextEditingController(text: widget.user?.email ?? '');
    _phoneController = TextEditingController(text: widget.user?.phone ?? '');
    _passwordController = TextEditingController();
    _selectedRoleSlug = widget.user?.role?.slug ?? widget.roles.first.slug;
    _isActive = widget.user?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _errorMessage = 'Your admin session is no longer available.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (_isEditing) {
        await widget.authController.apiService.updateAdminStaffUser(
          token: token,
          userId: widget.user!.id,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          roleSlug: _selectedRoleSlug,
          isActive: _isActive,
          password: _passwordController.text.trim().isEmpty
              ? null
              : _passwordController.text.trim(),
        );
      } else {
        await widget.authController.apiService.createAdminStaffUser(
          token: token,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          roleSlug: _selectedRoleSlug,
          isActive: _isActive,
          password: _passwordController.text.trim(),
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  InputDecoration _fieldDecoration(String label, {String? hint}) {
    const borderColor = Color(0x2EF5EDE0);
    const focusColor = Color(0x8FD4A04A);

    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFF1A110D),
      labelStyle: const TextStyle(
        color: Color(0xD9F5EDE0),
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: Color(0x66F5EDE0), fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: focusColor, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFC96D63)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE08B80), width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = screenSize.width < 640 ? screenSize.width - 32 : 460.0;
    final maxContentHeight = screenSize.height * 0.74;
    final dialogTheme = Theme.of(context).copyWith(
      inputDecorationTheme: const InputDecorationTheme(
        floatingLabelStyle: TextStyle(
          color: Color(0xFFF3E5CF),
          fontWeight: FontWeight.w700,
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Color(0xFFD4A04A),
        selectionColor: Color(0x44D4A04A),
        selectionHandleColor: Color(0xFFD4A04A),
      ),
    );

    return Theme(
      data: dialogTheme,
      child: AlertDialog(
        backgroundColor: const Color(0xFF140C08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
        contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
        actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isEditing ? 'Edit Staff User' : 'Add Staff User',
              style: const TextStyle(
                color: Color(0xFFF8F1E7),
                fontSize: 23,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _isEditing
                  ? 'Update the staff account details, role, and status.'
                  : 'Create a staff account with the correct role and access status.',
              style: const TextStyle(
                color: Color(0xB8F5EDE0),
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: dialogWidth,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxContentHeight),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final useWideLayout = constraints.maxWidth >= 420;

                    final phoneField = TextFormField(
                      controller: _phoneController,
                      style: const TextStyle(
                        color: Color(0xFFF8F1E7),
                        fontSize: 14.5,
                      ),
                      decoration: _fieldDecoration('Phone'),
                    );

                    final roleField = DropdownButtonFormField<String>(
                      initialValue: _selectedRoleSlug,
                      dropdownColor: const Color(0xFF211611),
                      style: const TextStyle(
                        color: Color(0xFFF8F1E7),
                        fontSize: 14.5,
                      ),
                      iconEnabledColor: const Color(0xFFD4A04A),
                      decoration: _fieldDecoration('Role'),
                      items: widget.roles
                          .map(
                            (role) => DropdownMenuItem<String>(
                              value: role.slug,
                              child: Text(
                                role.name,
                                style: const TextStyle(
                                  color: Color(0xFFF8F1E7),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedRoleSlug = value;
                          });
                        }
                      },
                    );

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_errorMessage != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x2AB34E43),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0x33E08B80),
                              ),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Color(0xFFF2C3BC),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _nameController,
                          style: const TextStyle(
                            color: Color(0xFFF8F1E7),
                            fontSize: 14.5,
                          ),
                          decoration: _fieldDecoration('Full Name'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Name is required.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          style: const TextStyle(
                            color: Color(0xFFF8F1E7),
                            fontSize: 14.5,
                          ),
                          decoration: _fieldDecoration('Email'),
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            if (email.isEmpty || !email.contains('@')) {
                              return 'Enter a valid email.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        if (useWideLayout)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: phoneField),
                              const SizedBox(width: 12),
                              Expanded(child: roleField),
                            ],
                          )
                        else ...[
                          phoneField,
                          const SizedBox(height: 12),
                          roleField,
                        ],
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          style: const TextStyle(
                            color: Color(0xFFF8F1E7),
                            fontSize: 14.5,
                          ),
                          decoration: _fieldDecoration(
                            _isEditing ? 'New Password (Optional)' : 'Password',
                          ),
                          validator: (value) {
                            if (!_isEditing &&
                                (value == null || value.trim().length < 8)) {
                              return 'Password must be at least 8 characters.';
                            }
                            if (_isEditing &&
                                value != null &&
                                value.trim().isNotEmpty &&
                                value.trim().length < 8) {
                              return 'Password must be at least 8 characters.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          value: _isActive,
                          onChanged: (value) =>
                              setState(() => _isActive = value),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          activeThumbColor: const Color(0xFFD4A04A),
                          activeTrackColor: const Color(0x55D4A04A),
                          title: const Text(
                            'Active Account',
                            style: TextStyle(
                              color: Color(0xFFF8F1E7),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Inactive staff cannot use the system.',
                            style: TextStyle(color: Color(0xA6F5EDE0)),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _submit,
            child: Text(_isSaving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
    );
  }
}

class _MenuItemDialog extends StatefulWidget {
  const _MenuItemDialog({
    required this.authController,
    required this.categories,
    this.menuItem,
  });

  final AuthController authController;
  final List<AdminCategory> categories;
  final AdminMenuItem? menuItem;

  @override
  State<_MenuItemDialog> createState() => _MenuItemDialogState();
}

class _MenuItemDialogState extends State<_MenuItemDialog> {
  static const int _maxImageBytes = 5 * 1024 * 1024;
  static final TextInputFormatter _priceInputFormatter =
      TextInputFormatter.withFunction((oldValue, newValue) {
        final text = newValue.text;
        if (text.isEmpty) {
          return newValue;
        }

        final validPricePattern = RegExp(r'^\d+(\.\d{0,2})?$');
        return validPricePattern.hasMatch(text) ? newValue : oldValue;
      });

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late int _selectedCategoryId;
  late bool _isAvailable;
  late bool _isActive;
  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.menuItem != null;

  @override
  void initState() {
    super.initState();
    final firstCategoryId = widget.categories.first.id;
    _selectedCategoryId = widget.menuItem?.categoryId ?? firstCategoryId;
    _nameController = TextEditingController(text: widget.menuItem?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.menuItem?.description ?? '',
    );
    _priceController = TextEditingController(
      text: (widget.menuItem?.price ?? 0).toStringAsFixed(2),
    );
    _isAvailable = widget.menuItem?.isAvailable ?? true;
    _isActive = widget.menuItem?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );

    final file = result?.files.single;
    if (file == null || file.bytes == null) {
      return;
    }

    if (file.size > _maxImageBytes) {
      setState(() {
        _errorMessage = 'Image must be 5MB or smaller.';
      });
      return;
    }

    setState(() {
      _selectedImageBytes = file.bytes;
      _selectedImageName = file.name;
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _errorMessage = 'Your admin session is no longer available.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final price = double.parse(_priceController.text.trim());

      if (_isEditing) {
        await widget.authController.apiService.updateAdminMenuItem(
          token: token,
          menuItemId: widget.menuItem!.id,
          categoryId: _selectedCategoryId,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          price: price,
          isAvailable: _isAvailable,
          isActive: _isActive,
          imageFile: _selectedImageBytes != null
              ? AdminUploadFile(
                  fileName: _selectedImageName ?? 'menu-image.jpg',
                  bytes: _selectedImageBytes!,
                )
              : null,
        );
      } else {
        await widget.authController.apiService.createAdminMenuItem(
          token: token,
          categoryId: _selectedCategoryId,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          price: price,
          isAvailable: _isAvailable,
          isActive: _isActive,
          imageFile: _selectedImageBytes != null
              ? AdminUploadFile(
                  fileName: _selectedImageName ?? 'menu-image.jpg',
                  bytes: _selectedImageBytes!,
                )
              : null,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  InputDecoration _fieldDecoration(
    String label, {
    String? hint,
    bool alignLabelWithHint = false,
  }) {
    const borderColor = Color(0x2EF5EDE0);
    const focusColor = Color(0x8FD4A04A);

    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: alignLabelWithHint,
      filled: true,
      fillColor: const Color(0xFF1A110D),
      labelStyle: const TextStyle(
        color: Color(0xD9F5EDE0),
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: Color(0x66F5EDE0), fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: focusColor, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFC96D63)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE08B80), width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = screenSize.width < 640 ? screenSize.width - 32 : 500.0;
    final maxContentHeight = screenSize.height * 0.78;
    final hasCurrentImage = widget.menuItem?.imageUrl?.isNotEmpty == true;
    final dialogTheme = Theme.of(context).copyWith(
      inputDecorationTheme: const InputDecorationTheme(
        floatingLabelStyle: TextStyle(
          color: Color(0xFFF3E5CF),
          fontWeight: FontWeight.w700,
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Color(0xFFD4A04A),
        selectionColor: Color(0x44D4A04A),
        selectionHandleColor: Color(0xFFD4A04A),
      ),
    );

    return Theme(
      data: dialogTheme,
      child: AlertDialog(
        backgroundColor: const Color(0xFF1A100B),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
        actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isEditing ? 'Edit Menu Item' : 'Add Menu Item',
              style: const TextStyle(
                color: Color(0xFFF8F1E7),
                fontSize: 23,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _isEditing
                  ? 'Update the menu item details, image, and visibility.'
                  : 'Add a new menu item with real category and pricing details.',
              style: const TextStyle(
                color: Color(0xB8F5EDE0),
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: dialogWidth,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxContentHeight),
            child: Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final useWideLayout = constraints.maxWidth >= 440;

                      Widget buildImagePreview() => Container(
                        width: double.infinity,
                        height: useWideLayout ? 124 : 140,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: const Color(0xFF16100C),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0x24F5EDE0)),
                        ),
                        child: _selectedImageBytes != null
                            ? Image.memory(
                                _selectedImageBytes!,
                                fit: BoxFit.cover,
                              )
                            : hasCurrentImage
                            ? Image.network(
                                widget.menuItem!.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const _MenuImagePlaceholder(),
                              )
                            : const _MenuImagePlaceholder(),
                      );

                      Widget buildToggleTile({
                        required String title,
                        required String subtitle,
                        required bool value,
                        required ValueChanged<bool> onChanged,
                      }) => SwitchListTile(
                        value: value,
                        onChanged: onChanged,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeThumbColor: const Color(0xFFD4A04A),
                        activeTrackColor: const Color(0x55D4A04A),
                        title: Text(
                          title,
                          style: const TextStyle(
                            color: Color(0xFFF8F1E7),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          subtitle,
                          style: const TextStyle(
                            color: Color(0xA6F5EDE0),
                            fontSize: 12.5,
                          ),
                        ),
                      );

                      final categoryField = DropdownButtonFormField<int>(
                        initialValue: _selectedCategoryId,
                        dropdownColor: const Color(0xFF211611),
                        style: const TextStyle(
                          color: Color(0xFFF8F1E7),
                          fontSize: 14.5,
                        ),
                        iconEnabledColor: const Color(0xFFD4A04A),
                        decoration: _fieldDecoration('Category'),
                        items: widget.categories
                            .map(
                              (category) => DropdownMenuItem<int>(
                                value: category.id,
                                child: Text(
                                  category.name,
                                  style: const TextStyle(
                                    color: Color(0xFFF8F1E7),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _selectedCategoryId = value;
                            });
                          }
                        },
                      );

                      final priceField = TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [_priceInputFormatter],
                        style: const TextStyle(
                          color: Color(0xFFF8F1E7),
                          fontSize: 14.5,
                        ),
                        decoration: _fieldDecoration('Price', hint: '0.00'),
                        validator: (value) {
                          final parsed = double.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'Enter a valid price.';
                          }
                          return null;
                        },
                      );

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_errorMessage != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x2AB34E43),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0x33E08B80),
                                ),
                              ),
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: Color(0xFFF2C3BC),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (useWideLayout)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 5, child: buildImagePreview()),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 6,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Item Image',
                                        style: TextStyle(
                                          color: Color(0xFFF8F1E7),
                                          fontSize: 14,
                                          letterSpacing: 0.2,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Upload a real product image stored through Laravel storage.',
                                        style: TextStyle(
                                          color: Color(0x9EF5EDE0),
                                          fontSize: 12.5,
                                          height: 1.35,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      OutlinedButton.icon(
                                        onPressed: _isSaving
                                            ? null
                                            : _pickImage,
                                        icon: const Icon(
                                          Icons.upload_file_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          _selectedImageBytes != null
                                              ? 'Change Image'
                                              : 'Upload Image',
                                        ),
                                      ),
                                      if (_selectedImageName != null) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          _selectedImageName!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xB3F5EDE0),
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ] else if (hasCurrentImage) ...[
                                        const SizedBox(height: 8),
                                        const Text(
                                          'Current image will be kept if unchanged.',
                                          style: TextStyle(
                                            color: Color(0xB3F5EDE0),
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            const Text(
                              'Item Image',
                              style: TextStyle(
                                color: Color(0xFFF8F1E7),
                                fontSize: 14,
                                letterSpacing: 0.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Upload a real product image stored through Laravel storage.',
                              style: TextStyle(
                                color: Color(0x9EF5EDE0),
                                fontSize: 12.5,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 10),
                            buildImagePreview(),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _isSaving ? null : _pickImage,
                                  icon: const Icon(
                                    Icons.upload_file_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _selectedImageBytes != null
                                        ? 'Change Image'
                                        : 'Upload Image',
                                  ),
                                ),
                                if (_selectedImageName != null)
                                  Text(
                                    _selectedImageName!,
                                    style: const TextStyle(
                                      color: Color(0xB3F5EDE0),
                                      fontSize: 12.5,
                                    ),
                                  )
                                else if (hasCurrentImage)
                                  const Text(
                                    'Current image will be kept if unchanged.',
                                    style: TextStyle(
                                      color: Color(0xB3F5EDE0),
                                      fontSize: 12.5,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 14),
                          if (useWideLayout)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: categoryField),
                                const SizedBox(width: 12),
                                Expanded(flex: 2, child: priceField),
                              ],
                            )
                          else ...[
                            categoryField,
                            const SizedBox(height: 12),
                            priceField,
                          ],
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _nameController,
                            style: const TextStyle(
                              color: Color(0xFFF8F1E7),
                              fontSize: 14.5,
                            ),
                            decoration: _fieldDecoration('Item Name'),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Item name is required.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _descriptionController,
                            minLines: 2,
                            maxLines: 2,
                            style: const TextStyle(
                              color: Color(0xFFF8F1E7),
                              fontSize: 14.5,
                              height: 1.35,
                            ),
                            decoration: _fieldDecoration(
                              'Description',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (useWideLayout)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: buildToggleTile(
                                    title: 'Available',
                                    subtitle: 'Controls ordering availability.',
                                    value: _isAvailable,
                                    onChanged: (value) =>
                                        setState(() => _isAvailable = value),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: buildToggleTile(
                                    title: 'Visible in Menu',
                                    subtitle:
                                        'Hide the item without deleting it.',
                                    value: _isActive,
                                    onChanged: (value) =>
                                        setState(() => _isActive = value),
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            buildToggleTile(
                              title: 'Available',
                              subtitle: 'Controls ordering availability.',
                              value: _isAvailable,
                              onChanged: (value) =>
                                  setState(() => _isAvailable = value),
                            ),
                            buildToggleTile(
                              title: 'Visible in Menu',
                              subtitle: 'Hide the item without deleting it.',
                              value: _isActive,
                              onChanged: (value) =>
                                  setState(() => _isActive = value),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _submit,
            child: Text(_isSaving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
    );
  }
}

class _MenuImagePlaceholder extends StatelessWidget {
  const _MenuImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A120D), Color(0xFF110A07)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, color: Color(0x99D4A04A), size: 34),
            SizedBox(height: 8),
            Text(
              'No image selected',
              style: TextStyle(color: Color(0x99F5EDE0)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late bool _isActive;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.category != null;

  InputDecoration _fieldDecoration(
    String label, {
    String? hint,
    bool alignLabelWithHint = false,
  }) {
    const borderColor = Color(0x30F5EDE0);
    const focusColor = Color(0x99D4A04A);

    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: alignLabelWithHint,
      filled: true,
      fillColor: const Color(0xFF1A120E),
      labelStyle: const TextStyle(
        color: Color(0xD9F5EDE0),
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: const TextStyle(
        color: Color(0xFFF3E5CF),
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: const TextStyle(color: Color(0x66F5EDE0), fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: focusColor, width: 1.25),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFC96D63)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE08B80), width: 1.25),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.category?.description ?? '',
    );
    _isActive = widget.category?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _errorMessage = 'Your admin session is no longer available.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (_isEditing) {
        await widget.authController.apiService.updateAdminCategory(
          token: token,
          categoryId: widget.category!.id,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          isActive: _isActive,
        );
      } else {
        await widget.authController.apiService.createAdminCategory(
          token: token,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          isActive: _isActive,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = screenSize.width < 640 ? screenSize.width - 32 : 500.0;
    final dialogTheme = Theme.of(context).copyWith(
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Color(0xFFD4A04A),
        selectionColor: Color(0x44D4A04A),
        selectionHandleColor: Color(0xFFD4A04A),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppTheme.goldLight,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.goldLight,
          side: BorderSide(color: AppTheme.gold.withValues(alpha: 0.75)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.gold,
          foregroundColor: AppTheme.goldInk,
          disabledBackgroundColor: AppTheme.gold.withValues(alpha: 0.4),
          disabledForegroundColor: const Color(0x99F8F1E7),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.15,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );

    return Theme(
      data: dialogTheme,
      child: AlertDialog(
        backgroundColor: const Color(0xFF180F0B),
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isEditing ? 'Edit Category' : 'Add Category',
              style: const TextStyle(
                color: Color(0xFFF8F1E7),
                fontSize: 24,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _isEditing
                  ? 'Refine the category details and visibility for the admin menu.'
                  : 'Create a polished category for organizing your menu items.',
              style: const TextStyle(
                color: Color(0xB8F5EDE0),
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: dialogWidth,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x2AB34E43),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0x33E08B80)),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFFF2C3BC),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                TextFormField(
                  controller: _nameController,
                  style: const TextStyle(
                    color: Color(0xFFF8F1E7),
                    fontSize: 14.5,
                  ),
                  decoration: _fieldDecoration(
                    'Category Name',
                    hint: 'Espresso, Pastries, Seasonal Specials',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Category name is required.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 3,
                  style: const TextStyle(
                    color: Color(0xFFF8F1E7),
                    fontSize: 14.5,
                    height: 1.45,
                  ),
                  decoration: _fieldDecoration(
                    'Description',
                    hint:
                        'Optional short note for internal context or menu grouping.',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16100C),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0x24F5EDE0)),
                  ),
                  child: SwitchListTile(
                    value: _isActive,
                    onChanged: (value) => setState(() => _isActive = value),
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: const Color(0xFFD4A04A),
                    activeTrackColor: const Color(0x55D4A04A),
                    inactiveThumbColor: const Color(0xFFF8F1E7),
                    inactiveTrackColor: const Color(0x33F5EDE0),
                    title: const Text(
                      'Active Category',
                      style: TextStyle(
                        color: Color(0xFFF8F1E7),
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    subtitle: Text(
                      _isActive
                          ? 'Visible and usable across the admin flow.'
                          : 'Hidden from active use, but still available in admin.',
                      style: const TextStyle(
                        color: Color(0xA6F5EDE0),
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _submit,
            child: Text(_isSaving ? 'Saving...' : 'Save Category'),
          ),
        ],
      ),
    );
  }
}

class _CategoryListRow extends StatelessWidget {
  const _CategoryListRow({required this.category, required this.onEdit});

  final AdminCategory category;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14F5EDE0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            category.name,
            textAlign: TextAlign.left,
            style: const TextStyle(
              color: Color(0xFFF5EDE0),
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            category.description?.isNotEmpty == true
                ? category.description!
                : 'No description set.',
            textAlign: TextAlign.left,
            style: const TextStyle(color: Color(0xB3F5EDE0), height: 1.6),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.start,
            children: [
              _MiniMeta(
                label: 'Items',
                value: category.menuItemsCount.toString(),
              ),
              _MiniMeta(label: 'Sort', value: category.sortOrder.toString()),
              _MiniMeta(
                label: 'Status',
                value: category.isActive ? 'Active' : 'Inactive',
              ),
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuItemRow extends StatelessWidget {
  const _MenuItemRow({
    super.key,
    required this.item,
    required this.isBusy,
    required this.onEdit,
    required this.onToggleAvailability,
    required this.onToggleVisibility,
    required this.onDelete,
  });

  final AdminMenuItem item;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onToggleAvailability;
  final VoidCallback onToggleVisibility;
  final VoidCallback onDelete;

  String get _priceLabel => 'P ${item.price.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final hasImage = item.imageUrl?.isNotEmpty == true;

    return Opacity(
      opacity: isBusy ? 0.72 : 1,
      child: IgnorePointer(
        ignoring: isBusy,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0x14F5EDE0))),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final detailsWidth = hasImage
                  ? (constraints.maxWidth - 242).clamp(
                      260.0,
                      constraints.maxWidth,
                    )
                  : constraints.maxWidth;

              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.description?.isNotEmpty == true
                        ? item.description!
                        : 'No description set.',
                    style: const TextStyle(
                      color: Color(0xB3F5EDE0),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MiniMeta(
                        label: 'Category',
                        value: item.category?.name ?? 'No Category',
                      ),
                      _MiniMeta(label: 'Price', value: _priceLabel),
                      _MiniMeta(
                        label: 'Available',
                        value: item.isAvailable ? 'Yes' : 'No',
                      ),
                      _MiniMeta(
                        label: 'Visible',
                        value: item.isActive ? 'Yes' : 'Hidden',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: isBusy ? null : onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                      TextButton(
                        onPressed: isBusy ? null : onToggleAvailability,
                        child: Text(
                          item.isAvailable
                              ? 'Mark Unavailable'
                              : 'Mark Available',
                        ),
                      ),
                      TextButton(
                        onPressed: isBusy ? null : onToggleVisibility,
                        child: Text(item.isActive ? 'Hide Item' : 'Show Item'),
                      ),
                      TextButton(
                        onPressed: isBusy ? null : onDelete,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFE08B80),
                        ),
                        child: const Text('Archive'),
                      ),
                      if (isBusy)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                ],
              );

              if (!hasImage) {
                return details;
              }

              return Wrap(
                spacing: 22,
                runSpacing: 18,
                crossAxisAlignment: WrapCrossAlignment.start,
                children: [
                  _MenuItemCardImage(
                    key: ValueKey('menu-image-${item.id}-${item.imageUrl}'),
                    imageUrl: item.imageUrl!,
                  ),
                  SizedBox(width: detailsWidth, child: details),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MenuItemCardImage extends StatefulWidget {
  const _MenuItemCardImage({super.key, required this.imageUrl});

  final String imageUrl;

  @override
  State<_MenuItemCardImage> createState() => _MenuItemCardImageState();
}

class _MenuItemCardImageState extends State<_MenuItemCardImage> {
  bool _hasError = false;

  @override
  void didUpdateWidget(covariant _MenuItemCardImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl && _hasError) {
      setState(() {
        _hasError = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return const SizedBox.shrink();
    }

    return Container(
      width: 220,
      height: 148,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF16100C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x24F5EDE0)),
      ),
      child: Image.network(
        widget.imageUrl,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (context, error, stackTrace) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _hasError = true;
              });
            }
          });

          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _StaffUserRow extends StatelessWidget {
  const _StaffUserRow({
    required this.user,
    required this.onEdit,
    required this.onToggleStatus,
    this.onArchive,
    this.onRestore,
  });

  final AdminStaffUser user;
  final VoidCallback? onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback? onArchive;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14F5EDE0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            user.name,
            style: const TextStyle(
              color: Color(0xFFF5EDE0),
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            [
              user.email,
              if (user.phone?.isNotEmpty == true) user.phone!,
            ].join(' • '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xB3F5EDE0),
              height: 1.45,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 104,
                child: _MiniMeta(
                  label: 'Role',
                  value: user.role?.name ?? 'No Role Assigned',
                ),
              ),
              SizedBox(
                width: 116,
                child: _MiniMeta(label: 'Status', value: user.accountStatus),
              ),
              if (user.createdAt != null)
                SizedBox(
                  width: 132,
                  child: _MiniMeta(
                    label: 'Created',
                    value: _formatAdminDate(user.createdAt!),
                  ),
                ),
              if (user.lastOrderDate != null)
                SizedBox(
                  width: 144,
                  child: _MiniMeta(
                    label: 'Last Order',
                    value: _formatAdminDate(user.lastOrderDate!),
                  ),
                ),
              if (onEdit != null)
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              if (onRestore != null)
                TextButton(onPressed: onRestore, child: const Text('Restore')),
              if (onRestore == null)
                TextButton(
                  onPressed: onToggleStatus,
                  child: Text(user.isActive ? 'Deactivate' : 'Reactivate'),
                ),
              if (onArchive != null)
                TextButton(onPressed: onArchive, child: const Text('Archive')),
              if (user.isCustomer)
                const Text(
                  'Customer profile and password are self-managed.',
                  style: TextStyle(
                    color: Color(0x9DF5EDE0),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuManagementData {
  const _MenuManagementData({
    required this.menuItems,
    required this.categories,
  });

  final List<AdminMenuItem> menuItems;
  final List<AdminCategory> categories;
}

class _MiniMeta extends StatelessWidget {
  const _MiniMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x201A120D), Color(0x161E140E)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x2CF5EDE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xDDF5EDE0),
              fontSize: 11.5,
              letterSpacing: 1.9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFFFDF5EA),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminPanelCard extends StatelessWidget {
  const _AdminPanelCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _AdminCoffeePalette.panelTop,
            _AdminCoffeePalette.panelBottom,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _AdminCoffeePalette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}
