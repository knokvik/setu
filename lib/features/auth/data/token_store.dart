import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_session.dart';

/// Tokens live in the platform keystore, never in shared preferences and never
/// in the clinical database (§14.1).
abstract interface class TokenStore {
  Future<AuthSession?> read();
  Future<void> write(AuthSession session);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  const SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'setu.auth.session.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<AuthSession?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return AuthSession.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } on Object {
      // A corrupt blob must not brick the app: drop it and ask for a login.
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(AuthSession session) => _storage.write(
    key: _key,
    value: jsonEncode(session.toJson()),
    aOptions: const AndroidOptions(encryptedSharedPreferences: true),
  );

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// In-memory store for tests and for the demo-safe flavour.
class InMemoryTokenStore implements TokenStore {
  AuthSession? _session;

  @override
  Future<AuthSession?> read() async => _session;

  @override
  Future<void> write(AuthSession session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}
