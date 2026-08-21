import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../repo/sync_repository.dart';
import '../security/jwt.dart';
import '../security/password_hasher.dart';

/// §13.2 — login with a rate limit, and tokens bound to a device.
class AuthApi {
  AuthApi({
    required this.repository,
    required this.jwt,
    this.hasher = const PasswordHasher(),
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  /// §13.2 — 5 attempts per 15 minutes per account.
  static const maxAttempts = 5;
  static const attemptWindow = Duration(minutes: 15);

  final SyncRepository repository;
  final JwtCodec jwt;
  final PasswordHasher hasher;
  final DateTime Function() _clock;

  final Map<String, List<DateTime>> _attempts = {};

  Router get router => Router()
    ..post('/login', _login)
    ..post('/refresh', _refresh);

  Future<Response> _login(Request request) async {
    final body = (jsonDecode(await request.readAsString()) as Map).cast<String, dynamic>();
    final code = body['worker_code'] as String? ?? '';
    final password = body['password'] as String? ?? '';
    final deviceId = body['device_id'] as String? ?? '';

    if (_isRateLimited(code)) {
      return _problem(429, 'TOO_MANY_ATTEMPTS', 'Too many login attempts. Try again later.');
    }

    final worker = await repository.findWorkerByCode(code);
    // Same response whether the account is missing, inactive, or the password
    // is wrong: distinguishing them tells an attacker which codes are real.
    if (worker == null || !worker.active || !hasher.verify(password, worker.passwordHash)) {
      _recordAttempt(code);
      return _problem(401, 'INVALID_CREDENTIALS', 'Worker code or password is incorrect.');
    }

    _attempts.remove(code);
    final now = _clock();

    return Response.ok(
      jsonEncode({
        'access_token': jwt.issue(JwtClaims(
          subject: worker.id,
          role: worker.role,
          deviceId: deviceId,
          phcId: worker.phcId,
          issuedAt: now,
          expiresAt: now.add(JwtCodec.accessTokenLifetime),
        )),
        'refresh_token': jwt.issue(JwtClaims(
          subject: worker.id,
          role: worker.role,
          deviceId: deviceId,
          phcId: worker.phcId,
          tokenType: 'refresh',
          issuedAt: now,
          expiresAt: now.add(JwtCodec.refreshTokenLifetime),
        )),
        'role': worker.role.wireName,
        'worker_id': worker.id,
      }),
      headers: {'content-type': 'application/json'},
    );
  }

  /// §13.2 — a long offline stretch is expected, so the device re-authenticates
  /// at sync time using a refresh token rather than prompting the worker
  /// mid-assessment. The token is bound to the device it was issued to.
  Future<Response> _refresh(Request request) async {
    final body = (jsonDecode(await request.readAsString()) as Map).cast<String, dynamic>();
    final token = body['refresh_token'] as String? ?? '';
    final deviceId = body['device_id'] as String? ?? '';

    final JwtClaims claims;
    try {
      claims = jwt.verify(token, now: _clock());
    } on JwtException catch (error) {
      return _problem(401, 'INVALID_REFRESH_TOKEN', error.message);
    }

    if (claims.tokenType != 'refresh') {
      return _problem(401, 'INVALID_REFRESH_TOKEN', 'That is not a refresh token.');
    }
    // Device binding: a stolen refresh token is useless on another handset.
    if (claims.deviceId != deviceId) {
      return _problem(401, 'DEVICE_MISMATCH', 'This token was issued to another device.');
    }
    if (await repository.isDeviceRevoked(deviceId)) {
      return _problem(403, 'DEVICE_REVOKED', 'This device has been revoked.');
    }

    final now = _clock();
    return Response.ok(
      jsonEncode({
        'access_token': jwt.issue(JwtClaims(
          subject: claims.subject,
          role: claims.role,
          deviceId: deviceId,
          phcId: claims.phcId,
          issuedAt: now,
          expiresAt: now.add(JwtCodec.accessTokenLifetime),
        )),
        'role': claims.role.wireName,
        'worker_id': claims.subject,
      }),
      headers: {'content-type': 'application/json'},
    );
  }

  bool _isRateLimited(String code) {
    final now = _clock();
    final recent = (_attempts[code] ?? const <DateTime>[])
        .where((at) => now.difference(at) < attemptWindow)
        .toList();
    _attempts[code] = recent;
    return recent.length >= maxAttempts;
  }

  void _recordAttempt(String code) => (_attempts[code] ??= []).add(_clock());

  static Response _problem(int status, String code, String detail) => Response(
    status,
    body: jsonEncode({
      'type': 'about:blank',
      'title': code,
      'status': status,
      'detail': detail,
      'retryable': status >= 500,
    }),
    headers: {'content-type': 'application/problem+json'},
  );
}
