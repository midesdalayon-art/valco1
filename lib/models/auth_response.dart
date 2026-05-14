import 'auth_user.dart';

class AuthResponse {
  const AuthResponse({required this.token, required this.user});

  final String token;
  final AuthUser user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final token = _extractToken(json);
    final userJson = _extractUser(json);

    return AuthResponse(
      token: token,
      user: userJson is Map
          ? AuthUser.fromJson(Map<String, dynamic>.from(userJson))
          : AuthUser.fromJson(const {}),
    );
  }

  static String _extractToken(Map<String, dynamic> json) {
    const tokenKeys = <String>[
      'token',
      'access_token',
      'plainTextToken',
      'plain_text_token',
    ];

    for (final key in tokenKeys) {
      final value = json[key];
      if (value != null) {
        final token = value.toString().trim();
        if (token.isNotEmpty) {
          return token;
        }
      }
    }

    final data = json['data'];
    if (data is Map) {
      return _extractToken(Map<String, dynamic>.from(data));
    }

    return '';
  }

  static dynamic _extractUser(Map<String, dynamic> json) {
    final user = json['user'];
    if (user != null) {
      return user;
    }

    final data = json['data'];
    if (data is Map) {
      final dataMap = Map<String, dynamic>.from(data);
      if (dataMap['user'] != null) {
        return dataMap['user'];
      }
      return dataMap;
    }

    return const {};
  }
}
