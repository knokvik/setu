import 'dart:convert';

import 'package:core_triage/core_triage.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:uuid/uuid.dart';

import 'api/auth_api.dart';
import 'api/cases_api.dart';
import 'api/sync_api.dart';
import 'repo/sync_repository.dart';
import 'security/jwt.dart';

/// Assembles the v1 API (§13.1, adapted to Dart).
///
/// Routing is plain shelf rather than Dart Frog's file-based codegen so the API
/// is directly unit-testable without the CLI; Dart Frog is a thin layer over
/// the same substrate, and the handler shapes are unchanged.
class SetuServer {
  SetuServer({
    required this.repository,
    required this.ruleset,
    required this.jwt,
    this.version = '0.1.0',
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  final SyncRepository repository;
  final RuleSet ruleset;
  final JwtCodec jwt;
  final String version;
  final DateTime Function() _clock;

  Handler get handler {
    final syncApi = SyncApi(repository: repository, ruleset: ruleset, clock: _clock);
    final authApi = AuthApi(repository: repository, jwt: jwt, clock: _clock);

    final casesApi = CasesApi(repository: repository, clock: _clock);

    final api = Router()
      ..mount('/api/v1/auth', authApi.router.call)
      ..mount('/api/v1/cases',
          Pipeline().addMiddleware(_authenticate).addHandler(casesApi.router.call))
      ..mount('/api/v1/sync', Pipeline().addMiddleware(_authenticate).addHandler(syncApi.router.call))
      ..get('/api/v1/health', (Request request) => Response.ok(
            jsonEncode({'status': 'ok', 'db': 'ok', 'version': version}),
            headers: {'content-type': 'application/json'},
          ));

    return Pipeline()
        .addMiddleware(_cors)
        .addMiddleware(_requestId)
        .addHandler(api.call);
  }

  /// Adds CORS headers to allow the dashboard to connect.
  Middleware get _cors => (innerHandler) => (request) async {
        if (request.method == 'OPTIONS') {
          return Response.ok('', headers: {
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
            'Access-Control-Allow-Headers': 'Origin, Content-Type, Authorization, x-request-id',
          });
        }
        final response = await innerHandler(request);
        return response.change(headers: {
          'Access-Control-Allow-Origin': '*',
          'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
          'Access-Control-Allow-Headers': 'Origin, Content-Type, Authorization, x-request-id',
        });
      };

  /// §13.3 — every response carries a request id for cross-log correlation.
  Middleware get _requestId => (innerHandler) => (request) async {
        final id = request.headers['x-request-id'] ?? const Uuid().v4();
        final response = await innerHandler(request);
        return response.change(headers: {'x-request-id': id});
      };

  /// §13.2 — role claims are verified server-side on every protected route.
  Middleware get _authenticate => (innerHandler) => (request) async {
        final header = request.headers['authorization'] ?? '';
        if (!header.toLowerCase().startsWith('bearer ')) {
          return _unauthenticated('Missing bearer token.');
        }
        try {
          final claims = jwt.verify(header.substring(7).trim(), now: _clock());
          if (claims.tokenType != 'access') {
            return _unauthenticated('Refresh tokens cannot be used for API calls.');
          }
          return await innerHandler(request.change(context: {'claims': claims}));
        } on JwtException catch (error) {
          return _unauthenticated(error.message);
        }
      };

  static Response _unauthenticated(String detail) => Response(
    401,
    body: jsonEncode({
      'type': 'about:blank',
      'title': 'UNAUTHENTICATED',
      'status': 401,
      'detail': detail,
      'retryable': false,
    }),
    headers: {'content-type': 'application/problem+json'},
  );
}
