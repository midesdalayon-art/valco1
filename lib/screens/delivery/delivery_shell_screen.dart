import 'package:flutter/material.dart';

import '../../state/auth_controller.dart';
import '../home_screen.dart';
import '../login_screen.dart';
import 'delivery_dashboard_screen.dart';
import 'delivery_order_list_screen.dart';
import 'delivery_ui.dart';

enum DeliverySection {
  dashboard('Dashboard', Icons.dashboard_outlined),
  orders('Orders', Icons.local_shipping_outlined),
  profile('Profile', Icons.person_outline);

  const DeliverySection(this.label, this.icon);

  final String label;
  final IconData icon;
}

class DeliveryShellScreen extends StatefulWidget {
  const DeliveryShellScreen({super.key, required this.authController});

  static const routeName = '/delivery';

  final AuthController authController;

  @override
  State<DeliveryShellScreen> createState() => _DeliveryShellScreenState();
}

class _DeliveryShellScreenState extends State<DeliveryShellScreen> {
  DeliverySection _section = DeliverySection.dashboard;

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user;
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1080;

    if (!widget.authController.isAuthenticated || user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        }
      });

      return const Scaffold(
        backgroundColor: DeliveryUi.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!widget.authController.isDeliveryRider) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Delivery rider access is required for this area.'),
            ),
          );
          Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
        }
      });

      return const Scaffold(
        backgroundColor: DeliveryUi.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: DeliveryUi.background,
      drawer: isDesktop
          ? null
          : Drawer(
              backgroundColor: DeliveryUi.background,
              child: _Sidebar(
                section: _section,
                onSelected: _selectSection,
                onLogout: _logout,
              ),
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (isDesktop)
              SizedBox(
                width: 300,
                child: _Sidebar(
                  section: _section,
                  onSelected: _selectSection,
                  onLogout: _logout,
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  _TopBar(
                    authController: widget.authController,
                    section: _section,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1320),
                          child: _buildContent(),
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
    );
  }

  void _selectSection(DeliverySection section) {
    final isMobile = MediaQuery.of(context).size.width < 1080;
    if (isMobile && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    setState(() => _section = section);
  }

  Future<void> _logout() async {
    await widget.authController.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  Widget _buildContent() {
    switch (_section) {
      case DeliverySection.dashboard:
        return DeliveryDashboardScreen(
          authController: widget.authController,
          onOpenOrders: () => setState(() => _section = DeliverySection.orders),
        );
      case DeliverySection.orders:
        return DeliveryOrderListScreen(authController: widget.authController);
      case DeliverySection.profile:
        return _ProfileSection(authController: widget.authController);
    }
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.section,
    required this.onSelected,
    required this.onLogout,
  });

  final DeliverySection section;
  final ValueChanged<DeliverySection> onSelected;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14303B), Color(0xFF0A171D)],
        ),
        border: Border(right: BorderSide(color: DeliveryUi.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0x22091419),
                borderRadius: DeliveryUi.radiusLg,
                border: Border.all(color: DeliveryUi.border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Valco Cafe',
                    style: TextStyle(
                      color: DeliveryUi.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'RIDER WORKSPACE',
                    style: TextStyle(
                      color: DeliveryUi.accentSoft,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Assigned jobs, pickups, drop-offs, and proof of delivery in one place.',
                    style: TextStyle(
                      color: DeliveryUi.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ...DeliverySection.values.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SidebarItem(
                  label: entry.label,
                  icon: entry.icon,
                  selected: section == entry,
                  onTap: () => onSelected(entry),
                ),
              ),
            ),
            const Spacer(),
            _SidebarItem(
              label: 'Logout',
              icon: Icons.logout_outlined,
              selected: false,
              onTap: () async => onLogout(),
              danger: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final tone = danger ? DeliveryUi.danger : DeliveryUi.accentSoft;

    return InkWell(
      onTap: onTap,
      borderRadius: DeliveryUi.radiusMd,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0x223FE0D5) : Colors.transparent,
          borderRadius: DeliveryUi.radiusMd,
          border: Border.all(
            color: selected ? tone.withValues(alpha: 0.35) : DeliveryUi.border,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: tone, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? DeliveryUi.textPrimary : DeliveryUi.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.authController, required this.section});

  final AuthController authController;
  final DeliverySection section;

  @override
  Widget build(BuildContext context) {
    final user = authController.user!;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: DeliveryUi.panelAlt,
          borderRadius: DeliveryUi.radiusLg,
          border: Border.all(color: DeliveryUi.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.label,
                    style: const TextStyle(
                      color: DeliveryUi.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Signed in as ${user.name}',
                    style: const TextStyle(color: DeliveryUi.textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0x1E58D2BE),
                borderRadius: DeliveryUi.radiusMd,
              ),
              child: Text(
                user.roleLabel.toUpperCase(),
                style: const TextStyle(
                  color: DeliveryUi.accentSoft,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.authController});

  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    final user = authController.user!;

    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: DeliveryUi.panelAlt,
            borderRadius: DeliveryUi.radiusLg,
            border: Border.all(color: DeliveryUi.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rider Profile',
                style: TextStyle(
                  color: DeliveryUi.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              _ProfileRow(label: 'Name', value: user.name),
              _ProfileRow(label: 'Email', value: user.email),
              _ProfileRow(label: 'Phone', value: user.phone ?? 'Not provided'),
              _ProfileRow(label: 'Role', value: user.roleLabel),
              _ProfileRow(
                label: 'Status',
                value: user.isActive ? 'Active' : 'Inactive',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(color: DeliveryUi.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: DeliveryUi.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
