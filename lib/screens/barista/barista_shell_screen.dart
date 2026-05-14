import 'package:flutter/material.dart';

import '../../state/auth_controller.dart';
import '../cashier_shell_screen.dart';
import '../home_screen.dart';
import '../login_screen.dart';
import 'barista_board_screen.dart';

class BaristaShellScreen extends StatelessWidget {
  const BaristaShellScreen({super.key, required this.authController});

  static const routeName = BaristaBoardScreen.routeName;

  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    if (!authController.isAuthenticated || authController.user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        }
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!authController.isBarista) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;

        final fallbackRoute = authController.isCashier
            ? CashierShellScreen.routeName
            : HomeScreen.routeName;
        Navigator.of(context).pushReplacementNamed(fallbackRoute);
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return BaristaBoardScreen(authController: authController);
  }
}
