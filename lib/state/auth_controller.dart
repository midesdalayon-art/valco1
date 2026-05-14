import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/auth_response.dart';
import '../models/auth_user.dart';
import '../services/api_service.dart';
import '../services/api_exception.dart';
import '../services/token_storage.dart';

class AuthController extends ChangeNotifier {
  static const loginFailureMessage = 'Invalid email or password';
  static const _connectionFailureMessage =
      'Unable to connect to Valco Cafe server';
  static const _serverFailureMessage = 'Server error, please try again';
  static const _mobileAccessDeniedMessage =
      'This account cannot use this mobile app.';
  static final RegExp _retryAfterPattern = RegExp(
    r'^Please wait (\d+) seconds? before trying again\.$',
  );

  AuthController({required this.apiService});

  final ApiService apiService;
  final TokenStorage _tokenStorage = createTokenStorage();

  AuthUser? user;
  String? _token;
  Timer? _loginRetryTimer;
  bool isBusy = false;
  String? errorMessage;

  bool get isAuthenticated =>
      _token != null && _token!.isNotEmpty && user != null;
  bool get isAdmin => user?.role?.slug == 'admin';
  bool get isCashier => user?.role?.slug == 'cashier';
  bool get isBarista => user?.role?.slug == 'barista';
  bool get isDeliveryRider => user?.role?.slug == 'delivery_rider';
  bool get isCustomer => user?.role?.slug == 'customer';
  String? get token => _token;

  void setError(String message) {
    _stopLoginRetryCountdown();
    errorMessage = message;
    notifyListeners();
  }

  Future<void> initialize() async {
    final token = await _tokenStorage.readToken();

    if (token == null || token.isEmpty) {
      return;
    }

    _token = token;

    try {
      final currentUser = await apiService.fetchCurrentUser(token);

      if (!_isAllowedOnCurrentPlatform(currentUser)) {
        await _tokenStorage.clearToken();
        _token = null;
        user = null;
        notifyListeners();
        return;
      }

      user = currentUser;
      errorMessage = null;
    } catch (_) {
      await _tokenStorage.clearToken();
      _token = null;
      user = null;
    }

    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    _stopLoginRetryCountdown();
    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await apiService.login(email: email, password: password);
      final authenticatedUser = await _resolveAuthenticatedUser(response);

      if (!_isAllowedOnCurrentPlatform(authenticatedUser)) {
        await _tokenStorage.clearToken();
        _token = null;
        user = null;
        throw Exception(_mobileAccessDeniedMessage);
      }

      _token = response.token;
      user = authenticatedUser;
      errorMessage = null;

      await _tokenStorage.writeToken(response.token);
    } catch (error) {
      _applyLoginFailureMessage(_displayableLoginError(error));
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> loginWithGoogle({required String idToken}) async {
    _stopLoginRetryCountdown();
    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await apiService.loginWithGoogle(idToken: idToken);
      final authenticatedUser = await _resolveAuthenticatedUser(response);

      if (!_isAllowedOnCurrentPlatform(authenticatedUser)) {
        await _tokenStorage.clearToken();
        _token = null;
        user = null;
        throw Exception(_mobileAccessDeniedMessage);
      }

      _token = response.token;
      user = authenticatedUser;

      await _tokenStorage.writeToken(response.token);
    } catch (error) {
      errorMessage = _displayableAuthError(error);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> loginWithFacebook({required String accessToken}) async {
    _stopLoginRetryCountdown();
    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await apiService.loginWithFacebook(
        accessToken: accessToken,
      );
      final authenticatedUser = await _resolveAuthenticatedUser(response);

      if (!_isAllowedOnCurrentPlatform(authenticatedUser)) {
        await _tokenStorage.clearToken();
        _token = null;
        user = null;
        throw Exception(_mobileAccessDeniedMessage);
      }

      _token = response.token;
      user = authenticatedUser;

      await _tokenStorage.writeToken(response.token);
    } catch (error) {
      final message = _displayableAuthError(error);
      errorMessage = message.isEmpty
          ? 'Facebook sign-in failed. Please try again.'
          : message;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String otp,
    String? phone,
  }) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await apiService.verifyRegistrationOtp(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        otp: otp,
        phone: phone,
      );
      final authenticatedUser = await _resolveAuthenticatedUser(response);

      if (!_isAllowedOnCurrentPlatform(authenticatedUser)) {
        await _tokenStorage.clearToken();
        _token = null;
        user = null;
        throw Exception(_mobileAccessDeniedMessage);
      }

      _token = response.token;
      user = authenticatedUser;

      await _tokenStorage.writeToken(response.token);
    } catch (error) {
      errorMessage = _displayableAuthError(error);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> requestRegistrationOtp({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
  }) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      await apiService.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        phone: phone,
      );
      return true;
    } catch (error) {
      errorMessage = _displayableAuthError(error);
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String name,
    required String email,
    String? phone,
    String? profilePhotoUrl,
  }) async {
    if (_token == null || _token!.isEmpty) {
      errorMessage = 'Your session has expired. Please sign in again.';
      notifyListeners();
      return false;
    }

    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      user = await apiService.updateCustomerProfile(
        token: _token!,
        name: name,
        email: email,
        phone: phone,
        profilePhotoUrl: profilePhotoUrl,
      );
      return true;
    } catch (error) {
      errorMessage = _displayableAuthError(error);
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _stopLoginRetryCountdown();
    isBusy = true;
    notifyListeners();

    try {
      if (_token != null && _token!.isNotEmpty) {
        await apiService.logout(_token!);
      }
    } catch (_) {
      // Local logout still proceeds even if the API request fails.
    } finally {
      await _tokenStorage.clearToken();

      _token = null;
      user = null;
      errorMessage = null;
      isBusy = false;
      notifyListeners();
    }
  }

  void _applyLoginFailureMessage(String message) {
    final match = _retryAfterPattern.firstMatch(message);
    if (match == null) {
      _stopLoginRetryCountdown();
      errorMessage = message;
      return;
    }

    final seconds = int.tryParse(match.group(1) ?? '');
    if (seconds == null || seconds <= 0) {
      _stopLoginRetryCountdown();
      errorMessage = message;
      return;
    }

    _startLoginRetryCountdown(seconds);
  }

  void _startLoginRetryCountdown(int seconds) {
    _stopLoginRetryCountdown();
    errorMessage = _formatLoginRetryMessage(seconds);

    var remainingSeconds = seconds;
    _loginRetryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      remainingSeconds -= 1;

      if (remainingSeconds <= 0) {
        _stopLoginRetryCountdown();
        errorMessage = null;
        notifyListeners();
        return;
      }

      errorMessage = _formatLoginRetryMessage(remainingSeconds);
      notifyListeners();
    });
  }

  void _stopLoginRetryCountdown() {
    _loginRetryTimer?.cancel();
    _loginRetryTimer = null;
  }

  String _displayableAuthError(Object error) {
    if (_isConnectionError(error)) {
      return _connectionFailureMessage;
    }

    if (error is ApiException) {
      if (error.statusCode <= 0) {
        return _connectionFailureMessage;
      }

      if (error.statusCode >= 500) {
        return _serverFailureMessage;
      }

      if (error.statusCode == 401 ||
          error.statusCode == 403 ||
          error.statusCode == 422 ||
          error.statusCode == 429) {
        return loginFailureMessage;
      }
    }

    final message = _sanitizeErrorMessage(error);
    return message.isEmpty ? loginFailureMessage : message;
  }

  String _displayableLoginError(Object error) {
    if (_isConnectionError(error)) {
      return _connectionFailureMessage;
    }

    if (error is ApiException) {
      if (error.statusCode <= 0) {
        return _connectionFailureMessage;
      }

      if (error.statusCode >= 500) {
        return _serverFailureMessage;
      }

      if (error.statusCode == 401 ||
          error.statusCode == 403 ||
          error.statusCode == 422 ||
          error.statusCode == 429) {
        return loginFailureMessage;
      }

      final message = error.message.trim();
      return message.isEmpty ? loginFailureMessage : message;
    }

    final message = _sanitizeErrorMessage(error);
    if (message.isEmpty) {
      return loginFailureMessage;
    }

    return message;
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

  String _sanitizeErrorMessage(Object error) {
    final rawMessage = error.toString().trim();
    if (rawMessage.isEmpty) {
      return '';
    }

    return rawMessage
        .replaceFirst(RegExp(r'^(Exception|Error|FormatException):\s*'), '')
        .replaceAll(RegExp(r'^"|"$', multiLine: true), '')
        .trim();
  }

  Future<AuthUser> _resolveAuthenticatedUser(AuthResponse response) async {
    final responseUser = response.user;
    if (responseUser.role != null && responseUser.role!.slug.isNotEmpty) {
      return responseUser;
    }

    try {
      return await apiService.fetchCurrentUser(response.token);
    } catch (_) {
      return responseUser;
    }
  }

  bool _isAllowedOnCurrentPlatform(AuthUser user) {
    if (kIsWeb) {
      return true;
    }

    // The mobile app now supports customer and delivery rider accounts.
    // Other roles still remain web-only until their mobile shells are intended
    // to be part of the app experience.
    return switch (user.role?.slug) {
      'customer' || 'delivery_rider' => true,
      _ => false,
    };
  }

  String _formatLoginRetryMessage(int seconds) {
    final unit = seconds == 1 ? 'second' : 'seconds';
    return 'Please wait $seconds $unit before trying again.';
  }

  @override
  void dispose() {
    _stopLoginRetryCountdown();
    super.dispose();
  }
}
