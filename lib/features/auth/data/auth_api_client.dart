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

class HttpAuthApi implements AuthApi {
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
      workerCode: workerCode,
    );
  }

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

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> payload) async {
    final http.Response response;
    try {
      response = await _http
          .post(
            baseUri.resolve(path),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(timeout);
    } on Exception catch (error) {
      // §12.1 — no network is normal, not an error to shout about.
      throw AuthException(AuthFailure.unreachable, error.toString());
    }

    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as Map).cast<String, dynamic>();
    }

    final problem = _tryDecode(response.body);
    final title = problem?['title'] as String?;
    throw AuthException(
      switch (response.statusCode) {
        401 => AuthFailure.invalidCredentials,
        403 => AuthFailure.deviceRevoked,
        429 => AuthFailure.rateLimited,
        _ => AuthFailure.serverError,
      },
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
