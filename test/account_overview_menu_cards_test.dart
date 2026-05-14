import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:valco/models/admin_order.dart';
import 'package:valco/models/auth_response.dart';
import 'package:valco/models/auth_user.dart';
import 'package:valco/models/menu_preview_item.dart';
import 'package:valco/models/role_info.dart';
import 'package:valco/screens/account_screen.dart';
import 'package:valco/services/api_service.dart';
import 'package:valco/state/auth_controller.dart';
import 'package:valco/state/cart_controller.dart';

void main() {
  testWidgets(
    'overview menu cards always render Add to Cart, Buy Now, and Favorite',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakeApiService();
      final authController = AuthController(apiService: api);
      await authController.login(
        email: 'customer@valcocafe.test',
        password: 'password123',
      );

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: AccountScreen(authController: authController),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chicken Sandwich'), findsOneWidget);
      expect(find.text('Cafe Latte'), findsOneWidget);
      expect(find.text('Mocha Frost'), findsOneWidget);
      expect(find.text('FOOD'), findsOneWidget);
      expect(find.text('COFFEE'), findsOneWidget);
      expect(find.text('BLENDED ICED COFFEE'), findsOneWidget);
      expect(find.text('Add to Cart'), findsNWidgets(3));
      expect(find.text('Buy Now'), findsNWidgets(3));
      expect(find.text('Favorite'), findsNWidgets(3));

      await tester.tap(find.text('Add to Cart').first);
      await tester.pump();

      expect(find.text('Chicken Sandwich added to cart'), findsOneWidget);
      final cartItems = container.read(cartItemsProvider);
      expect(cartItems, hasLength(1));
      expect(cartItems.single.menuItem.name, 'Chicken Sandwich');
    },
  );
}

class _FakeApiService extends ApiService {
  static const _customerRole = RoleInfo(
    id: 1,
    name: 'Customer',
    slug: 'customer',
  );

  static const _customerUser = AuthUser(
    id: 1,
    name: 'Valco Customer',
    email: 'customer@valcocafe.test',
    isActive: true,
    role: _customerRole,
  );

  final List<MenuPreviewItem> _menuItems = const [
    MenuPreviewItem(
      id: 1,
      name: 'Chicken Sandwich',
      price: 180,
      description: 'Savory bites prepared fresh for the lunch crowd.',
      categoryId: 10,
      categoryName: 'Food',
      isAvailable: true,
    ),
    MenuPreviewItem(
      id: 2,
      name: 'Cafe Latte',
      price: 145,
      description: 'Hot brewed coffee for your daily cafe ritual.',
      categoryId: 20,
      categoryName: 'Coffee',
      isAvailable: true,
    ),
    MenuPreviewItem(
      id: 3,
      name: 'Mocha Frost',
      price: 195,
      description: 'A chilled, creamy coffee blend topped for dessert vibes.',
      categoryId: 30,
      categoryName: 'Blended Iced Coffee',
      isAvailable: true,
    ),
  ];

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    return const AuthResponse(token: 'test-token', user: _customerUser);
  }

  @override
  Future<AuthUser> fetchCurrentUser(String token) async => _customerUser;

  @override
  Future<Map<String, dynamic>> fetchCustomerOverview(String token) async {
    return {
      'user': {
        'id': _customerUser.id,
        'name': _customerUser.name,
        'email': _customerUser.email,
        'is_active': true,
        'role': {
          'id': _customerRole.id,
          'name': _customerRole.name,
          'slug': _customerRole.slug,
        },
      },
      'stats': const <String, dynamic>{},
    };
  }

  @override
  Future<List<AdminOrder>> fetchCustomerActiveOrders(String token) async =>
      const [];

  @override
  Future<List<AdminOrder>> fetchCustomerOrderHistory(String token) async =>
      const [];

  @override
  Future<Map<String, dynamic>> fetchCustomerRewards(String token) async =>
      const <String, dynamic>{};

  @override
  Future<List<Map<String, dynamic>>> fetchCustomerAddresses(
    String token,
  ) async {
    return const [];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchCustomerFavorites(
    String token,
  ) async {
    return const [];
  }

  @override
  Future<Map<String, dynamic>> fetchCustomerReviews(String token) async =>
      const <String, dynamic>{'items': <Map<String, dynamic>>[]};

  @override
  Future<List<Map<String, dynamic>>> fetchCustomerNotifications(
    String token,
  ) async {
    return const [];
  }

  @override
  Future<Map<String, dynamic>> fetchCustomerPreferences(String token) async =>
      const <String, dynamic>{};

  @override
  Future<List<MenuPreviewItem>> fetchMenuPreview() async => _menuItems;
}
