import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'token_storage.dart';

class SecureTokenStorage implements TokenStorage {
  static const _tokenKey = 'valcocafe_token';

  const SecureTokenStorage();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<void> clearToken() async {
    await _storage.delete(key: _tokenKey);
  }

  @override
  Future<String?> readToken() async {
    return _storage.read(key: _tokenKey);
  }

  @override
  Future<void> writeToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }
}

class _MemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<void> clearToken() async {
    _token = null;
  }

  @override
  Future<String?> readToken() async {
    return _token;
  }

  @override
  Future<void> writeToken(String token) async {
    _token = token;
  }
}

TokenStorage createTokenStorageImpl() {
  if (Platform.isAndroid || Platform.isIOS) {
    return const SecureTokenStorage();
  }

  return _MemoryTokenStorage();
}
