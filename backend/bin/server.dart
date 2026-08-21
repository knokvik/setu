import 'dart:convert';
import 'dart:io';

import 'package:core_triage/core_triage.dart';
import 'package:postgres/postgres.dart';
import 'package:setu_backend/src/repo/in_memory_repository.dart';
import 'package:setu_backend/src/repo/postgres_repository.dart';
import 'package:setu_backend/src/repo/sync_repository.dart';
import 'package:setu_backend/src/security/jwt.dart';
import 'package:setu_backend/src/server.dart';
import 'package:shelf/shelf_io.dart' as io;

/// Entry point. Configuration comes from the environment; nothing secret is
/// ever committed or defaulted.
Future<void> main(List<String> args) async {
  final secret = Platform.environment['SETU_JWT_SECRET'];
  if (secret == null || secret.length < 32) {
    stderr.writeln('SETU_JWT_SECRET must be set and at least 32 characters.');
    exit(64);
  }

  final rulesetPath = Platform.environment['SETU_RULESET_PATH'] ?? '../rules/imci-mvp-1.0.0.json';
  final rulesetFile = File(rulesetPath);
  if (!rulesetFile.existsSync()) {
    stderr.writeln('Ruleset not found at $rulesetPath.');
    exit(66);
  }
  // §10.8 — refuse to start on an unparseable ruleset rather than serving
  // without the ability to verify a band (§13.5).
  final ruleset = RuleSet.fromJson(
    (jsonDecode(rulesetFile.readAsStringSync()) as Map).cast<String, dynamic>(),
  );

  final repository = await _openRepository();

  final server = SetuServer(
    repository: repository,
    ruleset: ruleset,
    jwt: JwtCodec(secret),
  );

  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final httpServer = await io.serve(server.handler, InternetAddress.anyIPv4, port);
  stdout.writeln('Setu backend listening on port ${httpServer.port} '
      '(ruleset ${ruleset.version}, signoff ${ruleset.clinicalSignoffStatus})');
}

Future<SyncRepository> _openRepository() async {
  final url = Platform.environment['DATABASE_URL'];
  if (url == null || url.isEmpty) {
    stdout.writeln('DATABASE_URL not set — running with the in-memory repository. '
        'This is for local development only; data is lost on restart.');
    return InMemorySyncRepository();
  }

  final uri = Uri.parse(url);
  final connection = await PostgresSyncRepository.connect(
    Endpoint(
      host: uri.host,
      port: uri.hasPort ? uri.port : 5432,
      database: uri.pathSegments.isEmpty ? 'setu' : uri.pathSegments.first,
      username: Uri.decodeComponent(uri.userInfo.split(':').first),
      password: uri.userInfo.contains(':')
          ? Uri.decodeComponent(uri.userInfo.split(':').last)
          : null,
    ),
    settings: ConnectionSettings(
      // TLS-only in anything but local development (§14.2).
      sslMode: uri.host == 'localhost' ? SslMode.disable : SslMode.require,
    ),
  );
  return PostgresSyncRepository(connection);
}
