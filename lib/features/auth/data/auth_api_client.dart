import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_session.dart';

abstract interface class AuthApi {
  Future<AuthSession> login({
    required String workerCode,
    required String password,
    required String deviceId,
  });

  /// §13.2 — exchanges a refresh token for a fresh access token at sync time.
  Future<AuthSession> refresh(AuthSession session);
}

/// Optional capabilities keep the original sync contract testable while
/// allowing the production HTTP client to grow registration and Google login.
abstract interface class AuthRegistrationApi {
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    String? facilityCode,
    required String deviceId,
  });
}

abstract interface class GoogleAuthApi {
  Future<AuthSession> loginWithGoogle({
    required String idToken,
    required String deviceId,
  });
}

abstract interface class AuthLogoutApi {
  Future<void> logout(AuthSession session);
}

class HttpAuthApi implements AuthApi, AuthRegistrationApi, GoogleAuthApi, AuthLogoutApi {
  HttpAuthApi({
    required this.baseUri,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
    DateTime Function()? clock,
  }) : _http = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now;

  final Uri baseUri;
  final http.Client _http;
  final Duration timeout;
  final DateTime Function() _clock;

  @override
  Future<AuthSession> login({
    required String workerCode,
    required String password,
    required String deviceId,
  }) async {
    final body = await _post('api/v1/auth/login', {
      'worker_code': workerCode,
      'password': password,
      'device_id': deviceId,
    });

    return AuthSession(
      workerId: body['worker_id'] as String,
      role: body['role'] as String,
      accessToken: body['access_token'] as String,
      refreshToken: body['refresh_token'] as String,
      // The server's lifetime is 15 minutes (§13.2); refresh happens well
      // before this matters, and an expired token never blocks the app.
      accessTokenExpiresAt: _clock().add(const Duration(minutes: 15)),
      deviceId: deviceId,
      workerCode: body['worker_code'] as String? ?? workerCode,
      email: workerCode.contains('@') ? workerCode.toLowerCase() : body['email'] as String?,
      workerName: body['worker_name'] as String?,
      facilityId: body['phc_id'] as String?,
      facilityName: body['phc_name'] as String?,
    );
  }

  @override
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    String? facilityCode,
    required String deviceId,
  }) async {
    final body = await _post('api/v1/auth/register', {
      'name': name,
      'email': email,
      'password': password,
      if (facilityCode != null && facilityCode.trim().isNotEmpty)
        'facility_code': facilityCode.trim(),
      'device_id': deviceId,
    });
    return _sessionFromBody(body, deviceId: deviceId, identifier: email);
  }

  @override
  Future<AuthSession> loginWithGoogle({
    required String idToken,
    required String deviceId,
  }) async {
    final body = await _post('api/v1/auth/google', {
      'id_token': idToken,
      'device_id': deviceId,
    });
    return _sessionFromBody(body, deviceId: deviceId);
  }

  AuthSession _sessionFromBody(
    Map<String, dynamic> body, {
    required String deviceId,
    String? identifier,
  }) => AuthSession(
    workerId: body['worker_id'] as String,
    role: body['role'] as String,
    accessToken: body['access_token'] as String,
    refreshToken: body['refresh_token'] as String,
    accessTokenExpiresAt: _clock().add(const Duration(minutes: 15)),
    deviceId: deviceId,
    workerCode: body['worker_code'] as String?,
    workerName: body['worker_name'] as String?,
    email: body['email'] as String? ?? identifier,
    facilityId: body['phc_id'] as String?,
    facilityName: body['phc_name'] as String?,
  );

  @override
  Future<AuthSession> refresh(AuthSession session) async {
    final body = await _post('api/v1/auth/refresh', {
      'refresh_token': session.refreshToken,
      'device_id': session.deviceId,
    });

    return session.copyWith(
      accessToken: body['access_token'] as String,
      accessTokenExpiresAt: _clock().add(const Duration(minutes: 15)),
    );
  }

  @override
  Future<void> logout(AuthSession session) async {
    try {
      await _post(
        'api/v1/auth/logout',
        {'device_id': session.deviceId},
        accessToken: session.accessToken,
      );
    } on AuthException catch (error) {
      // Local logout must always complete. A missing network is not a reason
      // to keep credentials on the phone.
      if (error.failure != AuthFailure.unreachable) rethrow;
    }
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> payload, {
    String? accessToken,
  }) async {
    final http.Response response;
    try {
      response = await _http
          .post(
            baseUri.resolve(path),
            headers: {
              'content-type': 'application/json',
              if (accessToken != null) 'authorization': 'Bearer $accessToken',
            },
            body: jsonEncode(payload),
          )
          .timeout(timeout);
    } on Exception catch (error) {
      // §12.1 — no network is normal, not an error to shout about.
      throw AuthException(AuthFailure.unreachable, error.toString());
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return (jsonDecode(response.body) as Map).cast<String, dynamic>();
    }

    final problem = _tryDecode(response.body);
    final title = problem?['title'] as String?;
    final failure = switch (title) {
      'NOT_PROVISIONED' => AuthFailure.notProvisioned,
      'INVALID_EMAIL' || 'WEAK_PASSWORD' || 'FACILITY_REQUIRED' || 'FACILITY_NOT_FOUND' => AuthFailure.invalidInput,
      'GOOGLE_NOT_CONFIGURED' || 'INVALID_GOOGLE_TOKEN' || 'GOOGLE_EMAIL_UNVERIFIED' => AuthFailure.googleUnavailable,
      _ => switch (response.statusCode) {
        401 => AuthFailure.invalidCredentials,
        403 => AuthFailure.deviceRevoked,
        429 => AuthFailure.rateLimited,
        _ => AuthFailure.serverError,
      },
    };
    throw AuthException(
      failure,
      problem?['detail'] as String? ?? title ?? 'HTTP ${response.statusCode}',
    );
  }

  static Map<String, dynamic>? _tryDecode(String body) {
    try {
      return (jsonDecode(body) as Map).cast<String, dynamic>();
    } on FormatException {
      return null;
    }
  }
}
