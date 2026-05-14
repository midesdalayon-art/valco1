import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  /// Override this with `--dart-define=VALCO_API_BASE_URL=http://<host>:8000/api`
  /// when you need a specific backend address.
  ///
  /// Web still uses localhost.
  ///
  /// Android defaults to the LAN address so the app keeps working after the
  /// USB cable is disconnected. If you want to use USB reverse forwarding
  /// instead, set `VALCO_USE_USB_REVERSE=true` and point
  /// `VALCO_API_BASE_URL` at `http://127.0.0.1:8000/api` while running:
  /// `adb reverse tcp:8000 tcp:8000`.
  ///
  /// In all LAN modes, Laravel must listen on all interfaces with:
  /// `php artisan serve --host=0.0.0.0 --port=8000`
  ///
  static const String _definedBaseUrl = String.fromEnvironment(
    'VALCO_API_BASE_URL',
    defaultValue: '',
  );
  static const bool _useUsbReverse = bool.fromEnvironment(
    'VALCO_USE_USB_REVERSE',
    defaultValue: false,
  );
  static const String geoapifyApiKey = String.fromEnvironment(
    'GEOAPIFY_API_KEY',
    defaultValue: '',
  );
  static const String geoapifyAutocompleteUrl =
      'https://api.geoapify.com/v1/geocode/autocomplete';

  static const String _webBaseUrl = 'http://127.0.0.1:8000/api';
  static const String _androidUsbBaseUrl = 'http://127.0.0.1:8000/api';
  static const String _androidLanBaseUrl = 'http://192.168.248.222:8000/api';

  static String get baseUrl {
    final definedBaseUrl = _normalizeBaseUrl(_definedBaseUrl);
    if (definedBaseUrl.isNotEmpty) {
      return definedBaseUrl;
    }

    if (kIsWeb) {
      return _webBaseUrl;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return _useUsbReverse ? _androidUsbBaseUrl : _androidLanBaseUrl;
    }

    return _androidLanBaseUrl;
  }

  static String get origin {
    final uri = Uri.parse(baseUrl);
    return '${uri.scheme}://${uri.authority}';
  }

  static Uri apiUri(String path) {
    final normalizedPath = _normalizeApiPath(path);
    return Uri.parse('$baseUrl$normalizedPath');
  }

  static String _normalizeApiPath(String path) {
    var normalizedPath = path.trim();

    if (normalizedPath.isEmpty) {
      return '/';
    }

    normalizedPath = normalizedPath.replaceFirst(RegExp(r'^/+'), '');

    if (normalizedPath == 'api') {
      return '/';
    }

    if (normalizedPath.startsWith('api/')) {
      normalizedPath = normalizedPath.substring(4);
    }

    if (normalizedPath.isEmpty) {
      return '/';
    }

    return '/$normalizedPath';
  }

  static String _normalizeBaseUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '';
    }

    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
