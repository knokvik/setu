import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:argon2/argon2.dart';

/// §13.2 — Argon2id password hashing.
///
/// Stored in PHC string format so the cost parameters travel with the hash and
/// can be raised later without invalidating existing accounts.
class PasswordHasher {
  const PasswordHasher({
    this.iterations = 3,
    this.memoryPowerOf2 = 16, // 64 MiB
    this.lanes = 4,
    this.hashLength = 32,
  });

  final int iterations;
  final int memoryPowerOf2;
  final int lanes;
  final int hashLength;

  static final _random = Random.secure();

  String hash(String password) {
    final salt = Uint8List.fromList(List<int>.generate(16, (_) => _random.nextInt(256)));
    final digest = _derive(password, salt, iterations, memoryPowerOf2, lanes, hashLength);

    return [
      r'$argon2id',
      r'v=19',
      'm=${1 << memoryPowerOf2},t=$iterations,p=$lanes',
      _b64(salt),
      _b64(digest),
    ].join(r'$');
  }

  /// Constant-time comparison: a timing side channel on password verification
  /// is a real, cheap attack.
  bool verify(String password, String encoded) {
    final parsed = _parse(encoded);
    if (parsed == null) return false;

    final candidate = _derive(
      password,
      parsed.salt,
      parsed.iterations,
      parsed.memoryPowerOf2,
      parsed.lanes,
      parsed.hash.length,
    );
    return _constantTimeEquals(candidate, parsed.hash);
  }

  /// True when the stored hash was made with weaker parameters than current
  /// policy, so the caller can transparently re-hash on next successful login.
  bool needsRehash(String encoded) {
    final parsed = _parse(encoded);
    if (parsed == null) return true;
    return parsed.iterations < iterations ||
        parsed.memoryPowerOf2 < memoryPowerOf2 ||
        parsed.lanes < lanes;
  }

  static Uint8List _derive(
    String password,
    Uint8List salt,
    int iterations,
    int memoryPowerOf2,
    int lanes,
    int length,
  ) {
    final parameters = Argon2Parameters(
      Argon2Parameters.ARGON2_id,
      salt,
      version: Argon2Parameters.ARGON2_VERSION_13,
      iterations: iterations,
      memoryPowerOf2: memoryPowerOf2,
      lanes: lanes,
    );
    final generator = Argon2BytesGenerator()..init(parameters);
    final out = Uint8List(length);
    generator.generateBytesFromString(password, out);
    return out;
  }

  static ({Uint8List salt, Uint8List hash, int iterations, int memoryPowerOf2, int lanes})? _parse(
    String encoded,
  ) {
    final parts = encoded.split(r'$');
    // ['', 'argon2id', 'v=19', 'm=…,t=…,p=…', salt, hash]
    if (parts.length != 6 || parts[1] != 'argon2id') return null;

    final costs = <String, int>{};
    for (final pair in parts[3].split(',')) {
      final kv = pair.split('=');
      if (kv.length == 2) costs[kv[0]] = int.tryParse(kv[1]) ?? 0;
    }
    final memory = costs['m'] ?? 0;
    if (memory <= 0) return null;

    try {
      return (
        salt: _unb64(parts[4]),
        hash: _unb64(parts[5]),
        iterations: costs['t'] ?? 1,
        memoryPowerOf2: memory.bitLength - 1,
        lanes: costs['p'] ?? 1,
      );
    } on FormatException {
      return null;
    }
  }

  static bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var index = 0; index < a.length; index++) {
      difference |= a[index] ^ b[index];
    }
    return difference == 0;
  }

  static String _b64(Uint8List bytes) => base64.encode(bytes).replaceAll('=', '');

  static Uint8List _unb64(String value) {
    final padded = value.padRight((value.length + 3) & ~3, '=');
    return Uint8List.fromList(base64.decode(padded));
  }
}
