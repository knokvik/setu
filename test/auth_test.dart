import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/auth/application/auth_controller.dart';
import 'package:setu/features/auth/data/auth_api_client.dart';
import 'package:setu/features/auth/data/auth_session.dart';
import 'package:setu/features/auth/data/token_store.dart';

final _now = DateTime.utc(2026, 8, 21, 10, 0);

AuthSession _session({DateTime? expiresAt, String accessToken = 'access-1'}) => AuthSession(
  workerId: 'worker-1',
  role: 'ASHA',
  accessToken: accessToken,
  refreshToken: 'refresh-1',
  accessTokenExpiresAt: expiresAt ?? _now.add(const Duration(minutes: 15)),
  deviceId: 'device-1',
  workerCode: 'W-114',
);

class _FakeAuthApi implements AuthApi {
  _FakeAuthApi({this.loginResult, this.refreshResult, this.loginError, this.refreshError});

  AuthSession? loginResult;
  AuthSession? refreshResult;
  AuthException? loginError;
  AuthException? refreshError;
  int refreshCalls = 0;

  @override
  Future<AuthSession> login({
    required String workerCode,
    required String password,
    required String deviceId,
  }) async {
    if (loginError != null) throw loginError!;
    return loginResult!;
  }

  @override
  Future<AuthSession> refresh(AuthSession session) async {
    refreshCalls++;
    if (refreshError != null) throw refreshError!;
    return refreshResult ?? session.copyWith(accessToken: 'access-2');
  }
}

void main() {
  late InMemoryTokenStore store;

  setUp(() => store = InMemoryTokenStore());

  AuthController controllerWith(AuthApi? api) => AuthController(
    tokenStore: store,
    deviceId: 'device-1',
    apiFactory: api == null ? null : () => api,
    clock: () => _now,
  );

  group('the clinical path never depends on auth (SI-8)', () {
    test('with no server configured the controller reports unconfigured', () async {
      final controller = controllerWith(null);
      addTearDown(controller.dispose);

      expect(await controller.restore(), isA<AuthUnconfigured>());
      expect(await controller.accessTokenForSync(), isNull);
    });

    test('signing in without a server is a no-op, not a crash', () async {
      final controller = controllerWith(null);
      addTearDown(controller.dispose);

      expect(
        await controller.signIn(workerCode: 'W-114', password: 'x'),
        isA<AuthUnconfigured>(),
      );
    });

    test('an unreachable server leaves the worker signed out, not blocked', () async {
      final api = _FakeAuthApi(
        loginError: const AuthException(AuthFailure.unreachable, 'no network'),
      );
      final controller = controllerWith(api);
      addTearDown(controller.dispose);

      final state = await controller.signIn(workerCode: 'W-114', password: 'x');

      expect(state, isA<AuthSignedOut>());
      expect((state as AuthSignedOut).lastFailure, AuthFailure.unreachable);
    });
  });

  group('sign in', () {
    test('a successful login is persisted for the next launch', () async {
      final api = _FakeAuthApi(loginResult: _session());
      final controller = controllerWith(api);
      addTearDown(controller.dispose);

      expect(await controller.signIn(workerCode: 'W-114', password: 'x'), isA<AuthSignedIn>());
      expect((await store.read())!.workerId, 'worker-1');

      // A fresh controller restores it without another login.
      final restored = controllerWith(api);
      addTearDown(restored.dispose);
      expect(await restored.restore(), isA<AuthSignedIn>());
    });

    test('bad credentials do not persist anything', () async {
      final api = _FakeAuthApi(
        loginError: const AuthException(AuthFailure.invalidCredentials),
      );
      final controller = controllerWith(api);
      addTearDown(controller.dispose);

      await controller.signIn(workerCode: 'W-114', password: 'wrong');
      expect(await store.read(), isNull);
    });

    test('signing out clears the stored session', () async {
      final api = _FakeAuthApi(loginResult: _session());
      final controller = controllerWith(api);
      addTearDown(controller.dispose);

      await controller.signIn(workerCode: 'W-114', password: 'x');
      await controller.signOut();

      expect(await store.read(), isNull);
      expect(controller.state, isA<AuthSignedOut>());
    });
  });

  group('§13.2 refresh at sync time', () {
    test('a live access token is used without contacting the server', () async {
      final api = _FakeAuthApi(loginResult: _session());
      final controller = controllerWith(api);
      addTearDown(controller.dispose);
      await controller.signIn(workerCode: 'W-114', password: 'x');

      expect(await controller.accessTokenForSync(), 'access-1');
      expect(api.refreshCalls, 0);
    });

    test('an expired access token refreshes itself silently', () async {
      // The field case: offline for a fortnight, token long dead, the worker
      // must not be prompted for a password mid-assessment.
      final api = _FakeAuthApi(
        loginResult: _session(expiresAt: _now.subtract(const Duration(days: 14))),
      );
      final controller = controllerWith(api);
      addTearDown(controller.dispose);
      await controller.signIn(workerCode: 'W-114', password: 'x');

      expect(await controller.accessTokenForSync(), 'access-2');
      expect(api.refreshCalls, 1);
      expect((await store.read())!.accessToken, 'access-2');
    });

    test('a token expiring within the minute is treated as already expired', () async {
      final api = _FakeAuthApi(
        loginResult: _session(expiresAt: _now.add(const Duration(seconds: 30))),
      );
      final controller = controllerWith(api);
      addTearDown(controller.dispose);
      await controller.signIn(workerCode: 'W-114', password: 'x');

      expect(await controller.accessTokenForSync(), 'access-2');
    });

    test('a revoked device clears the session so the worker is asked to sign in', () async {
      final api = _FakeAuthApi(
        loginResult: _session(expiresAt: _now.subtract(const Duration(days: 1))),
        refreshError: const AuthException(AuthFailure.deviceRevoked),
      );
      final controller = controllerWith(api);
      addTearDown(controller.dispose);
      await controller.signIn(workerCode: 'W-114', password: 'x');

      expect(await controller.accessTokenForSync(), isNull);
      expect(await store.read(), isNull);
      expect(controller.state, isA<AuthSignedOut>());
    });

    test('an unreachable refresh keeps the session — the queue just waits', () async {
      final api = _FakeAuthApi(
        loginResult: _session(expiresAt: _now.subtract(const Duration(days: 1))),
        refreshError: const AuthException(AuthFailure.unreachable),
      );
      final controller = controllerWith(api);
      addTearDown(controller.dispose);
      await controller.signIn(workerCode: 'W-114', password: 'x');

      expect(await controller.accessTokenForSync(), isNull);
      expect(await store.read(), isNotNull, reason: 'no network is not a reason to sign out');
      expect(controller.state, isA<AuthSignedIn>());
    });
  });

  group('token storage', () {
    test('a session round-trips through JSON without losing the device binding', () {
      final restored = AuthSession.fromJson(_session().toJson());
      expect(restored.deviceId, 'device-1');
      expect(restored.refreshToken, 'refresh-1');
      expect(restored.accessTokenExpiresAt, _session().accessTokenExpiresAt);
    });
  });
}
