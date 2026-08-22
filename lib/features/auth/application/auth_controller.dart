import 'dart:async';

import '../data/auth_api_client.dart';
import '../data/auth_session.dart';
import '../data/token_store.dart';

/// Whether this device is linked to a server, and with what identity.
///
/// This is deliberately not a gate on anything clinical. A worker who has never
/// logged in, or whose token expired three weeks ago in a village with no
/// signal, can still complete and save assessments (SI-8); the queue simply
/// waits.
sealed class AuthState {
  const AuthState();
}

class AuthUnconfigured extends AuthState {
  const AuthUnconfigured();
}

class AuthSignedOut extends AuthState {
  const AuthSignedOut({this.lastFailure});
  final AuthFailure? lastFailure;
}

class AuthSignedIn extends AuthState {
  const AuthSignedIn(this.session);
  final AuthSession session;
}

class AuthController {
  AuthController({
    required this.tokenStore,
    required this.deviceId,
    this.apiFactory,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TokenStore tokenStore;
  final String deviceId;

  /// Null when no server is configured — the app runs fully standalone.
  final AuthApi Function()? apiFactory;
  final DateTime Function() _clock;

  AuthState _state = const AuthUnconfigured();
  AuthState get state => _state;

  final _controller = StreamController<AuthState>.broadcast();
  Stream<AuthState> get stateStream => _controller.stream;

  Future<AuthState> restore() async {
    if (apiFactory == null) return _emit(const AuthUnconfigured());
    final session = await tokenStore.read();
    return _emit(session == null ? const AuthSignedOut() : AuthSignedIn(session));
  }

  Future<AuthState> signIn({String? workerCode, String? email, required String password}) async {
    final api = apiFactory?.call();
    if (api == null) return _emit(const AuthUnconfigured());
    final identifier = (email ?? workerCode ?? '').trim();
    if (identifier.isEmpty || password.isEmpty) {
      return _emit(const AuthSignedOut(lastFailure: AuthFailure.invalidInput));
    }

    try {
      final session = await api.login(
        workerCode: identifier,
        password: password,
        deviceId: deviceId,
      );
      await tokenStore.write(session);
      return _emit(AuthSignedIn(session));
    } on AuthException catch (error) {
      return _emit(AuthSignedOut(lastFailure: error.failure));
    }
  }

  Future<AuthState> register({
    required String name,
    required String email,
    required String password,
    String? facilityCode,
  }) async {
    final api = apiFactory?.call();
    if (api == null) return _emit(const AuthUnconfigured());
    // Explicit downcast: type promotion does not survive the conditional's
    // least-upper-bound, which collapses the intersection back to AuthApi.
    final registration = api is AuthRegistrationApi ? api as AuthRegistrationApi : null;
    if (registration == null) {
      return _emit(const AuthSignedOut(lastFailure: AuthFailure.serverError));
    }
    try {
      final session = await registration.register(
        name: name.trim(),
        email: email.trim().toLowerCase(),
        password: password,
        facilityCode: facilityCode,
        deviceId: deviceId,
      );
      await tokenStore.write(session);
      return _emit(AuthSignedIn(session));
    } on AuthException catch (error) {
      return _emit(AuthSignedOut(lastFailure: error.failure));
    }
  }

  Future<AuthState> signInWithGoogle({required String idToken}) async {
    final api = apiFactory?.call();
    if (api == null) return _emit(const AuthUnconfigured());
    final google = api is GoogleAuthApi ? api as GoogleAuthApi : null;
    if (google == null || idToken.trim().isEmpty) {
      return _emit(const AuthSignedOut(lastFailure: AuthFailure.googleUnavailable));
    }
    try {
      final session = await google.loginWithGoogle(idToken: idToken, deviceId: deviceId);
      await tokenStore.write(session);
      return _emit(AuthSignedIn(session));
    } on AuthException catch (error) {
      return _emit(AuthSignedOut(lastFailure: error.failure));
    }
  }

  Future<void> signOut() async {
    final current = _state;
    final api = apiFactory?.call();
    final logoutApi = api is AuthLogoutApi ? api as AuthLogoutApi : null;
    if (current is AuthSignedIn && logoutApi != null) {
      try {
        await logoutApi.logout(current.session);
      } on AuthException {
        // The local clear below is the security boundary.
      }
    }
    await tokenStore.clear();
    _emit(apiFactory == null ? const AuthUnconfigured() : const AuthSignedOut());
  }

  /// Returns a usable access token, refreshing first if it has expired.
  ///
  /// Called at sync time only. Returning null is normal and never surfaces as
  /// an error to the worker: it just means the queue keeps waiting.
  Future<String?> accessTokenForSync() async {
    final current = _state;
    if (current is! AuthSignedIn) return null;

    if (current.session.isAccessTokenUsable(_clock())) {
      return current.session.accessToken;
    }

    final api = apiFactory?.call();
    if (api == null) return null;

    try {
      final refreshed = await api.refresh(current.session);
      await tokenStore.write(refreshed);
      _emit(AuthSignedIn(refreshed));
      return refreshed.accessToken;
    } on AuthException catch (error) {
      // A rejected refresh token means the device was revoked or the token
      // aged out: clear it and ask for a login the next time the worker looks.
      if (error.failure == AuthFailure.invalidCredentials ||
          error.failure == AuthFailure.deviceRevoked) {
        await tokenStore.clear();
        _emit(AuthSignedOut(lastFailure: error.failure));
      }
      return null;
    }
  }

  AuthState _emit(AuthState state) {
    _state = state;
    if (!_controller.isClosed) _controller.add(state);
    return state;
  }

  void dispose() => unawaited(_controller.close());
}
