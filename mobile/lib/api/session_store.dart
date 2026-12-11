import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'models.dart';

abstract interface class SessionStore {
  Future<AuthSession?> read();
  Future<void> write(AuthSession session);
  Future<void> clear();
}

/// Token'ları iOS Keychain / Android Keystore korumasında saklar.
class SecureSessionStore implements SessionStore {
  static const _key = 'session';
  static const _storage = FlutterSecureStorage();

  @override
  Future<AuthSession?> read() async {
    final value = await _storage.read(key: _key);
    return value == null ? null : AuthSession.fromJson(jsonDecode(value) as Json);
  }

  @override
  Future<void> write(AuthSession session) =>
      _storage.write(key: _key, value: jsonEncode(session.toJson()));

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
