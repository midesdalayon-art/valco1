import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/admin/admin_shell_screen.dart';
import 'screens/account_screen.dart';
import 'screens/barista/barista_shell_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/cashier_shell_screen.dart';
import 'screens/delivery/delivery_shell_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/facebook_auth_initializer.dart';
import 'services/api_service.dart';
import 'state/auth_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await initializeFacebookAuthSdk();
  } catch (error) {
    debugPrint('Facebook SDK initialization failed: $error');
  }

  final authController = AuthController(apiService: ApiService());
  await authController.initialize();

  runApp(ProviderScope(child: ValcoApp(authController: authController)));
}

class ValcoApp extends StatelessWidget {
  const ValcoApp({super.key, required this.authController});

  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: authController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Valco Cafe',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.theme,
          routes: {
            HomeScreen.routeName: (_) => HomeScreen(
              apiService: authController.apiService,
              authController: authController,
            ),
            LoginScreen.routeName: (_) =>
                LoginScreen(authController: authController),
            AccountScreen.routeName: (_) =>
                AccountScreen(authController: authController),
            CartScreen.routeName: (_) =>
                CartScreen(authController: authController),
            CashierShellScreen.routeName: (_) =>
                CashierShellScreen(authController: authController),
            BaristaShellScreen.routeName: (_) =>
                BaristaShellScreen(authController: authController),
            DeliveryShellScreen.routeName: (_) =>
                DeliveryShellScreen(authController: authController),
            AdminShellScreen.routeName: (_) =>
                AdminShellScreen(authController: authController),
          },
          initialRoute: HomeScreen.routeName,
        );
      },
    );
  }
}
