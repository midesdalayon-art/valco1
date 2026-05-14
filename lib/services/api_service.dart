import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/admin_category.dart';
import '../models/admin_dashboard.dart';
import '../models/admin_archive.dart';
import '../models/admin_menu_item.dart';
import '../models/admin_order.dart';
import '../models/admin_report.dart';
import '../models/admin_setting.dart';
import '../models/admin_staff_user.dart';
import '../models/auth_response.dart';
import '../models/auth_user.dart';
import '../models/customer_checkout_result.dart';
import '../models/cashier_dashboard_data.dart';
import '../models/cashier_shift_data.dart';
import '../models/barista_dashboard.dart';
import '../models/barista_item.dart';
import '../models/barista_order.dart';
import '../models/delivery_dashboard_data.dart';
import '../models/delivery_order.dart';
import '../models/gallery_item.dart';
import '../models/menu_preview_item.dart';
import '../models/notification_sound_setting.dart';
import '../models/our_story_content.dart';
import '../models/role_info.dart';
import '../config/api_config.dart';
import 'api_exception.dart';

class ApiService {
  static final StreamController<void> ourStoryUpdates =
      StreamController<void>.broadcast();

  final http.Client _client = http.Client();
  static const String _connectionFailureMessage =
      'Unable to connect to Valco Cafe server. Please check that the backend is running and the API address is correct.';

  Future<String> ping() async {
    final response = await _client.get(Uri.parse('${ApiConfig.baseUrl}/ping'));

    if (response.statusCode == 200) {
      final body = response.body.trim();

      if (body.startsWith('{')) {
        final data = jsonDecode(body);
        if (data is Map<String, dynamic>) {
          return data['message']?.toString() ?? 'No message';
        }
      }

      return body;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    late final http.Response response;

    try {
      response = await _client.post(
        ApiConfig.apiUri('auth/login'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'password': password,
          'device_name': 'flutter_mobile',
        }),
      );
    } catch (error) {
      if (_isConnectionError(error)) {
        throw const ApiException(
          statusCode: -1,
          message: _connectionFailureMessage,
        );
      }

      rethrow;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw ApiException(
      statusCode: response.statusCode,
      message: _extractErrorMessage(response),
    );
  }

  bool _isConnectionError(Object error) {
    if (error is http.ClientException || error is TimeoutException) {
      return true;
    }

    final message = error.toString().toLowerCase();
    return message.contains('socketexception') ||
        message.contains('clientexception') ||
        message.contains('timeoutexception') ||
        message.contains('connection refused') ||
        message.contains('connection timed out') ||
        message.contains('failed host lookup') ||
        message.contains('network is unreachable');
  }

  Future<AuthResponse> loginWithGoogle({required String idToken}) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/google'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'id_token': idToken,
        'device_name': 'flutter_web_google',
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AuthResponse> loginWithFacebook({required String accessToken}) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/facebook'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'access_token': accessToken,
        'device_name': 'flutter_web_facebook',
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<Map<String, dynamic>> requestPasswordResetCode({
    required String email,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/password-reset/request'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'email': email}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> resetPassword({
    required String email,
    required String resetCode,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/password-reset/reset'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'email': email,
        'reset_code': resetCode,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register/request-otp'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<AuthResponse> verifyRegistrationOtp({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String otp,
    String? phone,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register/verify-otp'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'otp': otp,
        'device_name': 'flutter_web',
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AuthUser> fetchCurrentUser(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/auth/me'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<Map<String, dynamic>> fetchCustomerOverview(String token) async {
    return _getMap(token, '/customer/overview');
  }

  Future<AuthUser> updateCustomerProfile({
    required String token,
    required String name,
    required String email,
    String? phone,
    String? profilePhotoUrl,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/customer/profile'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'profile_photo_url': profilePhotoUrl,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> changeCustomerPassword({
    required String token,
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/customer/password'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminOrder>> fetchCustomerActiveOrders(String token) async {
    return _getList(token, '/customer/active-orders', AdminOrder.fromJson);
  }

  Future<List<AdminOrder>> fetchCustomerOrderHistory(String token) async {
    return _getList(token, '/orders', AdminOrder.fromJson);
  }

  Future<List<AdminOrder>> fetchCustomerOrders(String token) async {
    return _getList(token, '/orders', AdminOrder.fromJson);
  }

  Future<AdminOrder> fetchCustomerOrder({
    required String token,
    required int orderId,
  }) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/orders/$orderId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> reorderCustomerOrder({
    required String token,
    required int orderId,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/customer/orders/$orderId/reorder'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<Map<String, dynamic>>> fetchCustomerAddresses(String token) {
    return _getMapList(token, '/customer/addresses');
  }

  Future<AdminOrder> createCustomerQuickOrder({
    required String token,
    required int menuItemId,
    required int quantity,
    required String orderType,
    String? notes,
    String? deliveryAddress,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/customer/quick-order'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'menu_item_id': menuItemId,
        'quantity': quantity,
        'order_type': orderType,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (deliveryAddress != null && deliveryAddress.isNotEmpty)
          'delivery_address': deliveryAddress,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<Map<String, dynamic>> saveCustomerAddress({
    required String token,
    int? id,
    required Map<String, dynamic> payload,
  }) async {
    final response = id == null
        ? await _client.post(
            Uri.parse('${ApiConfig.baseUrl}/customer/addresses'),
            headers: {
              ..._authHeaders(token),
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
        : await _client.put(
            Uri.parse('${ApiConfig.baseUrl}/customer/addresses/$id'),
            headers: {
              ..._authHeaders(token),
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> deleteCustomerAddress({
    required String token,
    required int id,
  }) async {
    await _delete(token, '/customer/addresses/$id');
  }

  Future<void> setDefaultCustomerAddress({
    required String token,
    required int id,
  }) async {
    await _patchNoBody(token, '/customer/addresses/$id/default');
  }

  Future<List<Map<String, dynamic>>> fetchCustomerFavorites(String token) {
    return _getMapList(token, '/customer/favorites');
  }

  Future<void> saveCustomerFavorite({
    required String token,
    required int menuItemId,
    String? customizationNotes,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/customer/favorites'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'menu_item_id': menuItemId,
        'customization_notes': customizationNotes,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> deleteCustomerFavorite({
    required String token,
    required int id,
  }) async {
    await _delete(token, '/customer/favorites/$id');
  }

  Future<List<Map<String, dynamic>>> fetchCart(String token) {
    return _getCartItems(token);
  }

  Future<void> addToCart({
    required String token,
    required int menuItemId,
    int quantity = 1,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/cart/add'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'menu_item_id': menuItemId, 'quantity': quantity}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<Map<String, dynamic>> updateCartItem({
    required String token,
    required int menuItemId,
    required int quantity,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/cart/$menuItemId'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'quantity': quantity}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<Map<String, dynamic>> removeCartItem({
    required String token,
    required int menuItemId,
  }) async {
    final response = await _client.delete(
      Uri.parse('${ApiConfig.baseUrl}/cart/$menuItemId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<CustomerCheckoutResult> checkoutCustomerCart({
    required String token,
    required List<Map<String, dynamic>> items,
    String orderType = 'pickup',
    String? deliveryAddress,
    String paymentMethod = 'e_wallet',
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/checkout'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'order_type': orderType,
        'items': items,
        'payment_method': paymentMethod,
        if (deliveryAddress != null && deliveryAddress.isNotEmpty)
          'delivery_address': deliveryAddress,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return CustomerCheckoutResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<Map<String, dynamic>> fetchCustomerRewards(String token) {
    return _getMap(token, '/customer/rewards');
  }

  Future<void> redeemCustomerReward({
    required String token,
    required int id,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/customer/rewards/$id/redeem'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<Map<String, dynamic>> fetchCustomerReviews(String token) {
    return _getMap(token, '/customer/reviews');
  }

  Future<void> saveCustomerReview({
    required String token,
    int? id,
    int? orderId,
    required int rating,
    String? comment,
  }) async {
    final payload = {'rating': rating, 'comment': comment};
    if (orderId != null) {
      payload['order_id'] = orderId;
    }
    final response = id == null
        ? await _client.post(
            Uri.parse('${ApiConfig.baseUrl}/customer/reviews'),
            headers: {
              ..._authHeaders(token),
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
        : await _client.put(
            Uri.parse('${ApiConfig.baseUrl}/customer/reviews/$id'),
            headers: {
              ..._authHeaders(token),
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> deleteCustomerReview({
    required String token,
    required int id,
  }) async {
    await _delete(token, '/customer/reviews/$id');
  }

  Future<List<Map<String, dynamic>>> fetchCustomerNotifications(String token) {
    return _getMapList(token, '/customer/notifications');
  }

  Future<void> readCustomerNotification({
    required String token,
    required int id,
  }) async {
    await _patchNoBody(token, '/customer/notifications/$id/read');
  }

  Future<void> readAllCustomerNotifications(String token) {
    return _patchNoBody(token, '/customer/notifications/read-all');
  }

  Future<void> clearCustomerNotifications(String token) {
    return _delete(token, '/customer/notifications');
  }

  Future<Map<String, dynamic>> fetchCustomerPreferences(String token) {
    return _getMap(token, '/customer/preferences');
  }

  Future<Map<String, dynamic>> updateCustomerPreferences({
    required String token,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.put(
      Uri.parse('${ApiConfig.baseUrl}/customer/preferences'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> submitCustomerAccountAction({
    required String token,
    required String type,
    String? reason,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/customer/account-action'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'type': type, 'reason': reason}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<MenuPreviewItem>> fetchMenuPreview() async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/products'),
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(MenuPreviewItem.fromJson)
            .where((item) => item.isAvailable)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<MenuPreviewItem>> fetchProducts() async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/products'),
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(MenuPreviewItem.fromJson)
            .where((item) => item.isAvailable)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<MenuPreviewItem> fetchProduct(int id) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/products/$id'),
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return MenuPreviewItem.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminCategory>> fetchCategories() async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/categories'),
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(AdminCategory.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<GalleryItem>> fetchGallery() async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/gallery'),
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(GalleryItem.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<OurStoryContent> fetchOurStoryContent() async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/settings/our-story'),
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _decodeOurStoryContent(response.body);
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> logout(String token) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/logout'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminCategory>> fetchAdminCategories(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/categories'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      final categories = decoded is Map<String, dynamic>
          ? decoded['categories']
          : null;

      if (categories is List) {
        return categories
            .whereType<Map<String, dynamic>>()
            .map(AdminCategory.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminCategory> createAdminCategory({
    required String token,
    required String name,
    String? description,
    required bool isActive,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/admin/categories'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'description': description,
        'is_active': isActive,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminCategory.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminCategory> updateAdminCategory({
    required String token,
    required int categoryId,
    required String name,
    String? description,
    required bool isActive,
  }) async {
    final response = await _client.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/categories/$categoryId'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'description': description,
        'is_active': isActive,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminCategory.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminMenuItem>> fetchAdminMenuItems(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/menu'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      final items = decoded is Map<String, dynamic>
          ? decoded['menu_items']
          : null;

      if (items is List) {
        return items
            .whereType<Map<String, dynamic>>()
            .map(AdminMenuItem.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminMenuItem> createAdminMenuItem({
    required String token,
    required int categoryId,
    required String name,
    String? description,
    required double price,
    required bool isAvailable,
    required bool isActive,
    AdminUploadFile? imageFile,
  }) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse('${ApiConfig.baseUrl}/admin/menu'),
          )
          ..headers.addAll(_authHeaders(token))
          ..fields.addAll({
            'category_id': categoryId.toString(),
            'name': name,
            'price': price.toString(),
            'description': description ?? '',
            'is_available': isAvailable ? '1' : '0',
            'is_active': isActive ? '1' : '0',
          });

    if (imageFile != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageFile.bytes,
          filename: imageFile.fileName,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminMenuItem.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminMenuItem> updateAdminMenuItem({
    required String token,
    required int menuItemId,
    required int categoryId,
    required String name,
    String? description,
    required double price,
    required bool isAvailable,
    required bool isActive,
    AdminUploadFile? imageFile,
  }) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse('${ApiConfig.baseUrl}/admin/menu/$menuItemId'),
          )
          ..headers.addAll(_authHeaders(token))
          ..fields.addAll({
            '_method': 'PUT',
            'category_id': categoryId.toString(),
            'name': name,
            'price': price.toString(),
            'description': description ?? '',
            'is_available': isAvailable ? '1' : '0',
            'is_active': isActive ? '1' : '0',
          });

    if (imageFile != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageFile.bytes,
          filename: imageFile.fileName,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminMenuItem.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminMenuItem> updateAdminMenuAvailability({
    required String token,
    required int menuItemId,
    required bool isAvailable,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/menu/$menuItemId/availability'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'is_available': isAvailable}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminMenuItem.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminMenuItem> updateAdminMenuVisibility({
    required String token,
    required int menuItemId,
    required bool isActive,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/menu/$menuItemId/visibility'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'is_active': isActive}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminMenuItem.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> deleteAdminMenuItem({
    required String token,
    required int menuItemId,
  }) async {
    final response = await _client.delete(
      Uri.parse('${ApiConfig.baseUrl}/admin/menu/$menuItemId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminArchiveOverview> fetchAdminArchiveOverview(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/archive'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminArchiveOverview.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminMenuItem> restoreAdminArchivedMenuItem({
    required String token,
    required int menuItemId,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/archive/menu/$menuItemId/restore'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminMenuItem.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminStaffUser> restoreAdminArchivedStaffUser({
    required String token,
    required int userId,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/archive/users/$userId/restore'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminStaffUser.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminOrder>> fetchAdminOrders({
    required String token,
    String? status,
    String? source,
    String? orderType,
  }) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }
    if (source != null && source.isNotEmpty) {
      query['source'] = source;
    }
    if (orderType != null && orderType.isNotEmpty) {
      query['order_type'] = orderType;
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/admin/orders',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      final orders = decoded is Map<String, dynamic> ? decoded['orders'] : null;

      if (orders is List) {
        return orders
            .whereType<Map<String, dynamic>>()
            .map(AdminOrder.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminOrder>> fetchStaffQueue(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/staff/queue'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);

      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(AdminOrder.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<CashierDashboardData> fetchCashierDashboard(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/cashier/dashboard'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return CashierDashboardData.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<BaristaDashboard> getBaristaDashboard(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/barista/dashboard'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return BaristaDashboard.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<BaristaOrder>> getBaristaQueue(
    String token, {
    String? status,
  }) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/barista/queue',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final orders = decoded['orders'];

      if (orders is List) {
        return orders
            .whereType<Map<String, dynamic>>()
            .map(BaristaOrder.fromJson)
            .toList();
      }
      return const [];
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<BaristaOrder> getBaristaOrder(String token, int id) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/barista/orders/$id'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return BaristaOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<BaristaOrder> updateOrderStatus(
    String token,
    int id,
    String status,
  ) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/barista/orders/$id/status'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'status': status}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return BaristaOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<BaristaItem> markItemReady(
    String token,
    int itemId,
    bool isReady,
  ) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/barista/items/$itemId/ready'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'is_ready': isReady}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return BaristaItem.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<BaristaDashboard> fetchBaristaDashboard(String token) {
    return getBaristaDashboard(token);
  }

  Future<List<BaristaOrder>> fetchBaristaOrders({
    required String token,
    String? status,
  }) {
    return getBaristaQueue(token, status: status);
  }

  Future<BaristaOrder> fetchBaristaOrderDetails({
    required String token,
    required int orderId,
  }) {
    return getBaristaOrder(token, orderId);
  }

  Future<Map<String, dynamic>> updateBaristaOrderItemStatus({
    required String token,
    required int orderItemId,
    required String status,
  }) async {
    final item = await markItemReady(token, orderItemId, status == 'ready');
    return {
      'id': item.id,
      'name': item.name,
      'quantity': item.quantity,
      'notes': item.notes,
      'is_ready': item.isReady,
      'modifications': item.modifications,
    };
  }

  Future<Map<String, dynamic>> saveBaristaOrderItemNotes({
    required String token,
    required int orderItemId,
    required String notes,
  }) async {
    return {'id': orderItemId, 'notes': notes};
  }

  Future<BaristaOrder> markBaristaOrderReady({
    required String token,
    required int orderId,
  }) {
    return updateOrderStatus(token, orderId, 'ready');
  }

  Future<List<AdminOrder>> fetchCashierOrders({
    required String token,
    String? statusGroup,
    String? search,
    String? paymentStatus,
  }) async {
    final query = <String, String>{};
    if (statusGroup != null && statusGroup.isNotEmpty) {
      query['status_group'] = statusGroup;
    }
    if (search != null && search.isNotEmpty) {
      query['search'] = search;
    }
    if (paymentStatus != null && paymentStatus.isNotEmpty) {
      query['payment_status'] = paymentStatus;
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/cashier/orders',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final orders = decoded['orders'];

      if (orders is List) {
        return orders
            .whereType<Map<String, dynamic>>()
            .map(AdminOrder.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> fetchCashierOrderDetails({
    required String token,
    required int orderId,
  }) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/cashier/orders/$orderId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminOrder>> fetchCashierPayments({
    required String token,
    String? search,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/cashier/payments').replace(
      queryParameters: search == null || search.isEmpty
          ? null
          : {'search': search},
    );
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final orders = decoded['orders'];

      if (orders is List) {
        return orders
            .whereType<Map<String, dynamic>>()
            .map(AdminOrder.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> verifyCashierOrderPayment({
    required String token,
    required int orderId,
    required String method,
    double? cashReceived,
    String? reference,
    String? walletProvider,
  }) async {
    final payload = <String, dynamic>{'method': method};
    if (cashReceived != null) {
      payload['cash_received'] = cashReceived;
    }
    if (reference != null && reference.isNotEmpty) {
      payload['reference'] = reference;
    }
    if (walletProvider != null && walletProvider.isNotEmpty) {
      payload['wallet_provider'] = walletProvider;
    }

    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/orders/$orderId/verify-payment'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> lockCashierOrder({
    required String token,
    required int orderId,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/cashier/orders/$orderId/lock'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> unlockCashierOrder({
    required String token,
    required int orderId,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/cashier/orders/$orderId/unlock'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> updateCashierOrderStatus({
    required String token,
    required int orderId,
    required String status,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/orders/$orderId/status'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'status': status}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> createCashierOrder({
    required String token,
    String? customerName,
    String? customerPhone,
    String? customerNotes,
    String? guestName,
    String? guestPhone,
    String? pickupName,
    String? notes,
    required String orderType,
    required List<Map<String, dynamic>> items,
    Map<String, dynamic>? payment,
  }) async {
    final payload = <String, dynamic>{'order_type': orderType, 'items': items};
    if (customerName != null && customerName.isNotEmpty) {
      payload['customer_name'] = customerName;
    }
    if (customerPhone != null && customerPhone.isNotEmpty) {
      payload['customer_phone'] = customerPhone;
    }
    if (customerNotes != null && customerNotes.isNotEmpty) {
      payload['customer_notes'] = customerNotes;
    }
    if (guestName != null && guestName.isNotEmpty) {
      payload['guest_name'] = guestName;
    }
    if (guestPhone != null && guestPhone.isNotEmpty) {
      payload['guest_phone'] = guestPhone;
    }
    if (pickupName != null && pickupName.isNotEmpty) {
      payload['pickup_name'] = pickupName;
    }
    if (notes != null && notes.isNotEmpty) {
      payload['notes'] = notes;
    }
    if (payment != null) {
      payload['payment'] = payment;
    }

    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/cashier/orders'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminOrder>> fetchCashierReceipts({
    required String token,
    String? search,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/cashier/receipts').replace(
      queryParameters: search == null || search.isEmpty
          ? null
          : {'search': search},
    );
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final orders = decoded['orders'];

      if (orders is List) {
        return orders
            .whereType<Map<String, dynamic>>()
            .map(AdminOrder.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<CashierShiftData> fetchCashierShift(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/cashier/shift'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return CashierShiftData.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<DeliveryDashboardData> fetchDeliveryDashboard(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/delivery/dashboard'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return DeliveryDashboardData.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<DeliveryOrder>> fetchDeliveryOrders({
    required String token,
    String? status,
    String? search,
    bool todayOnly = false,
  }) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }
    if (search != null && search.isNotEmpty) {
      query['search'] = search;
    }
    if (todayOnly) {
      query['today'] = '1';
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/delivery/orders',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final orders = decoded['orders'];

      if (orders is List) {
        return orders
            .whereType<Map<String, dynamic>>()
            .map(DeliveryOrder.fromJson)
            .toList();
      }
      return const [];
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<DeliveryOrder> fetchDeliveryOrderDetails({
    required String token,
    required int orderId,
  }) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/delivery/orders/$orderId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return DeliveryOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<DeliveryOrder> acceptDeliveryOrder({
    required String token,
    required int orderId,
  }) {
    return _patchDeliveryOrder(
      token: token,
      orderId: orderId,
      pathSuffix: 'accept',
    );
  }

  Future<DeliveryOrder> markDeliveryPickedUp({
    required String token,
    required int orderId,
  }) {
    return _patchDeliveryOrder(
      token: token,
      orderId: orderId,
      pathSuffix: 'picked-up',
    );
  }

  Future<DeliveryOrder> markDeliveryOnTheWay({
    required String token,
    required int orderId,
  }) {
    return _patchDeliveryOrder(
      token: token,
      orderId: orderId,
      pathSuffix: 'on-the-way',
    );
  }

  Future<DeliveryOrder> markDeliveryDelivered({
    required String token,
    required int orderId,
    required PlatformFile proofPhoto,
    String? deliveryNotes,
    String? proofNote,
    String? receiverName,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/delivery/orders/$orderId/delivered'),
    );
    request.headers.addAll(_authHeaders(token));
    request.fields.addAll({
      '_method': 'PATCH',
      if (deliveryNotes != null && deliveryNotes.isNotEmpty)
        'delivery_notes': deliveryNotes,
      if (proofNote != null && proofNote.isNotEmpty) 'proof_note': proofNote,
      if (receiverName != null && receiverName.isNotEmpty)
        'receiver_name': receiverName,
    });

    final bytes = proofPhoto.bytes;
    if (bytes == null) {
      throw Exception('Selected proof photo could not be read.');
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'proof_photo',
        bytes,
        filename: proofPhoto.name,
      ),
    );

    debugPrint(
      'MarkDelivered multipart fields: ${request.fields} file=${proofPhoto.name} bytes=${bytes.length}',
    );

    final streamed = await _client.send(request);
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return DeliveryOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<DeliveryOrder> saveDeliveryNotes({
    required String token,
    required int orderId,
    required String deliveryNotes,
    DateTime? estimatedDeliveryTime,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/delivery/orders/$orderId/notes'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'delivery_notes': deliveryNotes,
        if (estimatedDeliveryTime != null)
          'estimated_delivery_time': estimatedDeliveryTime.toIso8601String(),
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return DeliveryOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> fetchAdminOrderDetails({
    required String token,
    required int orderId,
  }) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/orders/$orderId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> updateAdminOrderStatus({
    required String token,
    required int orderId,
    required String status,
    String? remarks,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/orders/$orderId/status'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'status': status,
        if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> cancelAdminOrder({
    required String token,
    required int orderId,
    required String reason,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/orders/$orderId/cancel'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'reason': reason}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> reverseAdminOrderPayment({
    required String token,
    required int orderId,
    required String reason,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/orders/$orderId/reverse-payment'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'reason': reason}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> voidAdminOrderTransaction({
    required String token,
    required int orderId,
    required String reason,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/orders/$orderId/void-transaction'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'reason': reason}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<AdminOrder>> fetchAdminKioskOrders({
    required String token,
    String? status,
  }) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/admin/kiosk/orders',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      final orders = decoded is Map<String, dynamic> ? decoded['orders'] : null;

      if (orders is List) {
        return orders
            .whereType<Map<String, dynamic>>()
            .map(AdminOrder.fromJson)
            .toList();
      }
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> fetchAdminKioskOrderDetails({
    required String token,
    required int orderId,
  }) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/kiosk/orders/$orderId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> updateAdminKioskOrderStatus({
    required String token,
    required int orderId,
    required String status,
    String? remarks,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/kiosk/orders/$orderId/status'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'status': status,
        if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> cancelAdminKioskOrder({
    required String token,
    required int orderId,
    required String reason,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/kiosk/orders/$orderId/cancel'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'reason': reason}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> reverseAdminKioskOrderPayment({
    required String token,
    required int orderId,
    required String reason,
  }) async {
    final response = await _client.patch(
      Uri.parse(
        '${ApiConfig.baseUrl}/admin/kiosk/orders/$orderId/reverse-payment',
      ),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'reason': reason}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminOrder> voidAdminKioskOrderTransaction({
    required String token,
    required int orderId,
    required String reason,
  }) async {
    final response = await _client.patch(
      Uri.parse(
        '${ApiConfig.baseUrl}/admin/kiosk/orders/$orderId/void-transaction',
      ),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'reason': reason}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminDashboard> fetchAdminDashboard(
    String token, {
    String? date,
    String? period,
  }) async {
    final query = <String, String>{};
    if (date != null && date.isNotEmpty) {
      query['date'] = date;
    }
    if (period != null && period.isNotEmpty) {
      query['period'] = period;
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/admin/dashboard',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminDashboard.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminStaffData> fetchAdminStaff(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/users'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final users = decoded['users'];
      final roles = decoded['roles'];

      return AdminStaffData(
        users: users is List
            ? users
                  .whereType<Map<String, dynamic>>()
                  .map(AdminStaffUser.fromJson)
                  .toList()
            : const [],
        roles: roles is List
            ? roles
                  .whereType<Map<String, dynamic>>()
                  .map(RoleInfo.fromJson)
                  .toList()
            : const [],
        staffRoles: decoded['staff_roles'] is List
            ? (decoded['staff_roles'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(RoleInfo.fromJson)
                  .toList()
            : const [],
        archivedUsers: decoded['archived_users'] is List
            ? (decoded['archived_users'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(AdminStaffUser.fromJson)
                  .toList()
            : const [],
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminStaffUser> createAdminStaffUser({
    required String token,
    required String name,
    required String email,
    String? phone,
    required String roleSlug,
    required bool isActive,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/admin/users'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'role_slug': roleSlug,
        'is_active': isActive,
        'password': password,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminStaffUser.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminStaffUser> updateAdminStaffUser({
    required String token,
    required int userId,
    required String name,
    required String email,
    String? phone,
    required String roleSlug,
    required bool isActive,
    String? password,
  }) async {
    final response = await _client.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/users/$userId'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'role_slug': roleSlug,
        'is_active': isActive,
        if (password != null && password.isNotEmpty) 'password': password,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminStaffUser.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminStaffUser> updateAdminStaffStatus({
    required String token,
    required int userId,
    required bool isActive,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/users/$userId/status'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({'is_active': isActive}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminStaffUser.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminStaffUser> archiveAdminUser({
    required String token,
    required int userId,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/admin/users/$userId/archive'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminStaffUser.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminReportData> fetchAdminReports({
    required String token,
    String? date,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/admin/reports').replace(
      queryParameters: date == null || date.isEmpty ? null : {'date': date},
    );
    final response = await _client.get(uri, headers: _authHeaders(token));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminReportData.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminSetting> fetchAdminSettings(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/settings'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminSetting.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminSetting> updateAdminSettings({
    required String token,
    required String cafeName,
    String? logoUrl,
    String? contactPhone,
    String? contactEmail,
    String? address,
    required double deliveryFee,
    String? notificationSoundSource,
    String? notificationSoundPreset,
    String? notificationSoundUrl,
  }) async {
    final response = await _client.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/settings'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'cafe_name': cafeName,
        'logo_url': logoUrl,
        'contact_phone': contactPhone,
        'contact_email': contactEmail,
        'address': address,
        'delivery_fee': deliveryFee,
        'notification_sound_source': notificationSoundSource,
        'notification_sound_preset': notificationSoundPreset,
        'notification_sound_url': notificationSoundUrl,
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminSetting.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<AdminSetting> uploadAdminNotificationSound({
    required String token,
    required AdminUploadFile file,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/admin/settings/notification-sound'),
    )..headers.addAll(_authHeaders(token));

    request.files.add(
      http.MultipartFile.fromBytes('file', file.bytes, filename: file.fileName),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AdminSetting.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<({AdminSetting setting, OurStoryContent ourStory})>
  saveAdminSettingsWorkspace({
    required String token,
    required String cafeName,
    String? logoUrl,
    String? contactPhone,
    String? contactEmail,
    required String notificationSoundSource,
    required String notificationSoundPreset,
    String? notificationSoundUrl,
    required String ourStoryTitle,
    required String ourStoryLabel,
    required String ourStoryDescriptionParagraph1,
    required String ourStoryDescriptionParagraph2,
    required String ourStoryImageAltText,
    AdminUploadFile? ourStoryImageFile,
    AdminUploadFile? notificationSoundFile,
  }) async {
    final payloadLog = {
      'cafe_name': cafeName,
      'logo_url': logoUrl,
      'contact_phone': contactPhone,
      'contact_email': contactEmail,
      'notification_sound_source': notificationSoundSource,
      'notification_sound_preset': notificationSoundPreset,
      'notification_sound_url': notificationSoundUrl,
      'our_story_title': ourStoryTitle,
      'our_story_label': ourStoryLabel,
      'our_story_description_paragraph_1': ourStoryDescriptionParagraph1,
      'our_story_description_paragraph_2': ourStoryDescriptionParagraph2,
      'our_story_image_alt_text': ourStoryImageAltText,
      'has_our_story_image_file': ourStoryImageFile != null,
      'has_notification_sound_file': notificationSoundFile != null,
    };
    debugPrint('Admin settings save payload: $payloadLog');

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/admin/settings/workspace'),
    )..headers.addAll(_authHeaders(token));

    request.fields.addAll({
      'cafe_name': cafeName,
      'notification_sound_source': notificationSoundSource,
      'notification_sound_preset': notificationSoundPreset,
      'our_story_title': ourStoryTitle,
      'our_story_label': ourStoryLabel,
      'our_story_description_paragraph_1': ourStoryDescriptionParagraph1,
      'our_story_description_paragraph_2': ourStoryDescriptionParagraph2,
      'our_story_image_alt_text': ourStoryImageAltText,
    });

    if (logoUrl != null && logoUrl.isNotEmpty) {
      request.fields['logo_url'] = logoUrl;
    }
    if (contactPhone != null && contactPhone.isNotEmpty) {
      request.fields['contact_phone'] = contactPhone;
    }
    if (contactEmail != null && contactEmail.isNotEmpty) {
      request.fields['contact_email'] = contactEmail;
    }
    if (notificationSoundUrl != null && notificationSoundUrl.isNotEmpty) {
      request.fields['notification_sound_url'] = notificationSoundUrl;
    }

    if (ourStoryImageFile != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'our_story_image',
          ourStoryImageFile.bytes,
          filename: ourStoryImageFile.fileName,
        ),
      );
    }

    if (notificationSoundFile != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'notification_sound_file',
          notificationSoundFile.bytes,
          filename: notificationSoundFile.fileName,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    debugPrint('Admin settings save response: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final setting = AdminSetting.fromJson(
        json['setting'] as Map<String, dynamic>,
      );
      final ourStory = _decodeOurStoryContent(
        jsonEncode(json['our_story'] as Map<String, dynamic>),
      );

      ourStoryUpdates.add(null);

      return (setting: setting, ourStory: ourStory);
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<OurStoryContent> updateAdminOurStoryContent({
    required String token,
    required String title,
    required String label,
    required String descriptionParagraph1,
    required String descriptionParagraph2,
    required String imageAltText,
    AdminUploadFile? imageFile,
  }) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse('${ApiConfig.baseUrl}/settings/our-story'),
          )
          ..headers.addAll(_authHeaders(token))
          ..fields.addAll({
            '_method': 'PUT',
            'title': title,
            'label': label,
            'description_paragraph_1': descriptionParagraph1,
            'description_paragraph_2': descriptionParagraph2,
            'image_alt_text': imageAltText,
          });

    if (imageFile != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageFile.bytes,
          filename: imageFile.fileName,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final content = _decodeOurStoryContent(response.body);
      ourStoryUpdates.add(null);
      return content;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<NotificationSoundSetting> fetchBaristaNotificationSoundSettings(
    String token,
  ) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/barista/settings/notifications'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return NotificationSoundSetting.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  Map<String, String> _authHeaders(String token) {
    return {'Accept': 'application/json', 'Authorization': 'Bearer $token'};
  }

  Future<Map<String, dynamic>> _getMap(String token, String path) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}$path'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<T>> _getList<T>(
    String token,
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}$path'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().map(fromJson).toList();
      }
      return const [];
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<List<Map<String, dynamic>>> _getMapList(
    String token,
    String path,
  ) async {
    return _getList(token, path, (json) => json);
  }

  Future<List<Map<String, dynamic>>> _getCartItems(String token) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/cart'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final items = decoded['items'];
        if (items is List) {
          return items.whereType<Map<String, dynamic>>().toList();
        }
      }
      return const [];
    }

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> _delete(String token, String path) async {
    final response = await _client.delete(
      Uri.parse('${ApiConfig.baseUrl}$path'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<void> _patchNoBody(String token, String path) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}$path'),
      headers: _authHeaders(token),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    throw Exception(_extractErrorMessage(response));
  }

  Future<DeliveryOrder> _patchDeliveryOrder({
    required String token,
    required int orderId,
    required String pathSuffix,
    Map<String, dynamic>? body,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/delivery/orders/$orderId/$pathSuffix'),
      headers: {..._authHeaders(token), 'Content-Type': 'application/json'},
      body: jsonEncode(body ?? const <String, dynamic>{}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return DeliveryOrder.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception(_extractErrorMessage(response));
  }

  String _extractErrorMessage(http.Response response) {
    final body = response.body.trim();

    if (body.isEmpty) {
      return 'Request failed with status ${response.statusCode}.';
    }

    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final errors = decoded['errors'];
        if (errors is Map<String, dynamic>) {
          for (final value in errors.values) {
            if (value is List && value.isNotEmpty) {
              final firstMessage = value.first?.toString();
              if (firstMessage != null && firstMessage.isNotEmpty) {
                return firstMessage;
              }
            }

            final singleMessage = value?.toString();
            if (singleMessage != null && singleMessage.isNotEmpty) {
              return singleMessage;
            }
          }
        }

        final message = decoded['message']?.toString();
        if (message != null && message.isNotEmpty) {
          return message;
        }
      }
    } catch (_) {
      // Fall back to the raw body when the response is not JSON.
    }

    return 'Request failed with status ${response.statusCode}: $body';
  }

  OurStoryContent _decodeOurStoryContent(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final imageUrl = json['image_url']?.toString().trim();

    if (imageUrl != null && imageUrl.isNotEmpty) {
      final separator = imageUrl.contains('?') ? '&' : '?';
      json['image_url'] =
          '$imageUrl${separator}v=${DateTime.now().millisecondsSinceEpoch}';
    }

    return OurStoryContent.fromJson(json);
  }
}

class AdminUploadFile {
  const AdminUploadFile({required this.fileName, required this.bytes});

  final String fileName;
  final Uint8List bytes;
}
