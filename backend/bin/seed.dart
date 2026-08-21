import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:setu_backend/src/security/jwt.dart';
import 'package:setu_backend/src/security/password_hasher.dart';
import 'package:uuid/uuid.dart';

/// Creates a PHC and a worker account.
///
/// There is deliberately no self-signup endpoint: accounts are provisioned by
/// an administrator, because a login on this system grants access to children's
/// clinical records.
///
/// Usage:
///   dart run bin/seed.dart --phc "Kondhwa PHC" --code W-114 \
///       --name "Sunita D." --role ASHA --password '...'
Future<void> main(List<String> args) async {
  final options = _parse(args);

  final code = options['code'];
  final name = options['name'];
  final password = options['password'];
  final roleName = options['role'] ?? 'ASHA';
  final phcName = options['phc'] ?? 'Demo PHC';

  if (code == null || name == null || password == null) {
    stderr.writeln('Usage: dart run bin/seed.dart --code W-114 --name "Sunita D." '
        '--password SECRET [--role ASHA|PEDIATRICIAN|PHC_ADMIN] [--phc "Name"]');
    exit(64);
  }

  final role = WorkerRoleX.fromWire(roleName);
  if (role == null) {
    stderr.writeln('Unknown role $roleName. Use ASHA, PEDIATRICIAN or PHC_ADMIN.');
    exit(64);
  }
  if (password.length < 10) {
    stderr.writeln('Refusing to create an account with a password under 10 characters.');
    exit(64);
  }

  final url = Platform.environment['DATABASE_URL'];
  if (url == null || url.isEmpty) {
    stderr.writeln('DATABASE_URL is not set. Seeding requires a real database.');
    exit(78);
  }

  final uri = Uri.parse(url);
  final connection = await Connection.open(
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
      sslMode: uri.host == 'localhost' ? SslMode.disable : SslMode.require,
    ),
  );

  const uuid = Uuid();
  final phcId = uuid.v4();

  await connection.execute(
    Sql.named('INSERT INTO phcs (id, name) VALUES (@id, @name) ON CONFLICT DO NOTHING'),
    parameters: {'id': phcId, 'name': phcName},
  );

  final existingPhc = await connection.execute(
    Sql.named('SELECT id FROM phcs WHERE name = @name LIMIT 1'),
    parameters: {'name': phcName},
  );
  final resolvedPhcId = existingPhc.first.toColumnMap()['id'].toString();

  // Argon2id at production cost. This is intentionally slow.
  final hash = const PasswordHasher().hash(password);

  await connection.execute(
    Sql.named('''
      INSERT INTO workers (id, code, name, role, phc_id, password_hash, active)
      VALUES (@id, @code, @name, @role, @phc_id, @hash, TRUE)
      ON CONFLICT (code) DO UPDATE SET
        name = EXCLUDED.name,
        role = EXCLUDED.role,
        password_hash = EXCLUDED.password_hash,
        active = TRUE
    '''),
    parameters: {
      'id': uuid.v4(),
      'code': code,
      'name': name,
      'role': role.wireName,
      'phc_id': resolvedPhcId,
      'hash': hash,
    },
  );

  await connection.close();
  stdout.writeln('Created/updated $code (${role.wireName}) at "$phcName".');
  stdout.writeln('The password is not stored anywhere in plain text — record it now.');
}

Map<String, String> _parse(List<String> args) {
  final options = <String, String>{};
  for (var index = 0; index < args.length - 1; index++) {
    if (args[index].startsWith('--')) {
      options[args[index].substring(2)] = args[index + 1];
    }
  }
  return options;
}
