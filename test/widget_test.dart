import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:valco/main.dart';
import 'package:valco/models/auth_response.dart';
import 'package:valco/models/auth_user.dart';
import 'package:valco/models/role_info.dart';
import 'package:valco/screens/home_screen.dart';
import 'package:valco/services/api_service.dart';
import 'package:valco/state/auth_controller.dart';

class FakeApiService extends ApiService {
  @override
  Future<String> ping() async => 'pong';

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    return AuthResponse(
      token: 'test-token',
      user: AuthUser(
        id: 1,
        name: 'Test User',
        email: email,
        phone: null,
        role: const RoleInfo(id: 1, name: 'Customer', slug: 'customer'),
        isActive: true,
      ),
    );
  }
}

void main() {
  testWidgets('app shows the Flutter home shell', (tester) async {
    final authController = AuthController(apiService: FakeApiService());

    await tester.pumpWidget(
      ProviderScope(
        child: ValcoApp(authController: authController),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
