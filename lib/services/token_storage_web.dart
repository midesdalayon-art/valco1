// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

import 'token_storage.dart';

class WebTokenStorage implements TokenStorage {
  static const _tokenKey = 'valcocafe_token';

  @override
  Future<void> clearToken() async {
    html.window.localStorage.remove(_tokenKey);
  }

  @override
  Future<String?> readToken() async {
    return html.window.localStorage[_tokenKey];
  }

  @override
  Future<void> writeToken(String token) async {
    html.window.localStorage[_tokenKey] = token;
  }
}

TokenStorage createTokenStorageImpl() => WebTokenStorage();
