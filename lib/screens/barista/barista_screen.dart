import 'package:flutter/material.dart';

import '../../state/auth_controller.dart';
import '../home_screen.dart';
import '../login_screen.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'queue_screen.dart';

enum _BaristaTab {
  dashboard('Dashboard', Icons.dashboard_outlined),
  queue('Queue', Icons.local_cafe_outlined),
  history('History', Icons.history_outlined);

  const _BaristaTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

class BaristaScreen extends StatefulWidget {
  const BaristaScreen({super.key, required this.authController});

  static const routeName = '/barista';

  final AuthController authController;

  @override
  State<BaristaScreen> createState() => _BaristaScreenState();
}

class _BaristaScreenState extends State<BaristaScreen> {
  _BaristaTab _currentTab = _BaristaTab.dashboard;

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

    if (!widget.authController.isBarista) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
        }
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentTab.label),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                user.roleLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              selectedIndex: _currentTab.index,
              onDestinationSelected: _selectTab,
              labelType: NavigationRailLabelType.all,
              destinations: _BaristaTab.values
                  .map(
                    (tab) => NavigationRailDestination(
                      icon: Icon(tab.icon),
                      label: Text(tab.label),
                    ),
                  )
                  .toList(),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _buildCurrentScreen(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _currentTab.index,
              onDestinationSelected: _selectTab,
              destinations: _BaristaTab.values
                  .map(
                    (tab) => NavigationDestination(
                      icon: Icon(tab.icon),
                      label: tab.label,
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Widget _buildCurrentScreen() {
    return switch (_currentTab) {
      _BaristaTab.dashboard => DashboardScreen(
          key: const ValueKey('dashboard'),
          authController: widget.authController,
        ),
      _BaristaTab.queue => QueueScreen(
          key: const ValueKey('queue'),
          authController: widget.authController,
        ),
      _BaristaTab.history => HistoryScreen(
          key: const ValueKey('history'),
          authController: widget.authController,
        ),
    };
  }

  void _selectTab(int index) {
    setState(() {
      _currentTab = _BaristaTab.values[index];
    });
  }
}
