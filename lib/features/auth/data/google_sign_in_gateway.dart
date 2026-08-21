import 'package:google_sign_in/google_sign_in.dart';

import 'auth_session.dart';

/// Thin adapter around the platform Google SDK. The SDK returns an OIDC ID
/// token; the SETU server verifies it and then issues the same mobile JWT used
/// by email/password login. No Google token is persisted by the app.
class GoogleSignInGateway {
  GoogleSignInGateway({GoogleSignIn? client}) : _client = client ?? GoogleSignIn.instance;

  final GoogleSignIn _client;
  Future<void>? _initialization;

  Future<String> authenticate() async {
    const clientId = String.fromEnvironment('SETU_GOOGLE_CLIENT_ID');
    const serverClientId = String.fromEnvironment('SETU_GOOGLE_SERVER_CLIENT_ID');
    await (_initialization ??= _client.initialize(
      clientId: clientId.isEmpty ? null : clientId,
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    ));
    try {
      if (!_client.supportsAuthenticate()) {
        throw const AuthException(AuthFailure.googleUnavailable, 'Google Sign-In is unavailable.');
      }
      final account = await _client.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthException(AuthFailure.googleUnavailable, 'Google did not return an ID token.');
      }
      return idToken;
    } on AuthException {
      rethrow;
    } on Object catch (error) {
      throw AuthException(AuthFailure.googleUnavailable, error.toString());
    }
  }

  Future<void> signOut() async {
    try {
      await _client.signOut();
    } on Object {
      // Local/server logout remains authoritative if the Google session is stale.
    }
  }
}
