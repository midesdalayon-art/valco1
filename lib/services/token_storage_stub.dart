import 'token_storage.dart';

class MemoryTokenStorage implements TokenStorage {
  static String? _token;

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

TokenStorage createTokenStorageImpl() => MemoryTokenStorage();
