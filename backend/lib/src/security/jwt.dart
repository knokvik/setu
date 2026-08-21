import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

enum WorkerRole { asha, pediatrician, phcAdmin }

extension WorkerRoleX on WorkerRole {
  String get wireName => switch (this) {
    WorkerRole.asha => 'ASHA',
    WorkerRole.pediatrician => 'PEDIATRICIAN',
    WorkerRole.phcAdmin => 'PHC_ADMIN',
  };

  static WorkerRole? fromWire(Object? value) {
    for (final role in WorkerRole.values) {
      if (role.wireName == value) return role;
    }
    return null;
  }
}

class JwtClaims {
  const JwtClaims({
    required this.subject,
    required this.role,
    required this.deviceId,
    required this.issuedAt,
    required this.expiresAt,
    this.phcId,
    this.tokenType = 'access',
  });

  final String subject;
  final WorkerRole role;
  final String deviceId;
  final String? phcId;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String tokenType;

  bool isExpired(DateTime now) => !now.isBefore(expiresAt);

  Map<String, dynamic> toJson() => {
    'sub': subject,
    'role': role.wireName,
    'device_id': deviceId,
    'phc_id': phcId,
    'typ': tokenType,
    'iat': issuedAt.millisecondsSinceEpoch ~/ 1000,
    'exp': expiresAt.millisecondsSinceEpoch ~/ 1000,
  };
}

class JwtException implements Exception {
  const JwtException(this.message);
  final String message;
  @override
  String toString() => 'JwtException: $message';
}

/// Minimal HS256 JWT. §13.2 requires role claims to be carried in the token and
/// enforced server-side on every route — the client hiding UI is not authz.
class JwtCodec {
  const JwtCodec(this.secret);

  final String secret;

  static const accessTokenLifetime = Duration(minutes: 15);
  static const refreshTokenLifetime = Duration(days: 30);

  String issue(JwtClaims claims) {
    const header = {'alg': 'HS256', 'typ': 'JWT'};
    final headerPart = _b64(utf8.encode(jsonEncode(header)));
    final payloadPart = _b64(utf8.encode(jsonEncode(claims.toJson())));
    final signature = _sign('$headerPart.$payloadPart');
    return '$headerPart.$payloadPart.$signature';
  }

  /// Verifies signature and expiry. Returns claims or throws — there is no
  /// "probably fine" path.
  JwtClaims verify(String token, {DateTime? now}) {
    final parts = token.split('.');
    if (parts.length != 3) throw const JwtException('malformed token');

    final expected = _sign('${parts[0]}.${parts[1]}');
    if (!_constantTimeEquals(expected, parts[2])) {
      throw const JwtException('signature mismatch');
    }

    final payload = jsonDecode(utf8.decode(_unb64(parts[1]))) as Map<String, dynamic>;
    final role = WorkerRoleX.fromWire(payload['role']);
    if (role == null) throw const JwtException('unknown role claim');

    final claims = JwtClaims(
      subject: payload['sub'] as String,
      role: role,
      deviceId: payload['device_id'] as String? ?? '',
      phcId: payload['phc_id'] as String?,
      tokenType: payload['typ'] as String? ?? 'access',
      issuedAt: DateTime.fromMillisecondsSinceEpoch((payload['iat'] as int) * 1000, isUtc: true),
      expiresAt: DateTime.fromMillisecondsSinceEpoch((payload['exp'] as int) * 1000, isUtc: true),
    );

    if (claims.isExpired(now ?? DateTime.now().toUtc())) {
      throw const JwtException('token expired');
    }
    return claims;
  }

  String _sign(String input) {
    final mac = Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(input));
    return _b64(Uint8List.fromList(mac.bytes));
  }

  static String _b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

  static Uint8List _unb64(String value) {
    final padded = value.padRight((value.length + 3) & ~3, '=');
    return Uint8List.fromList(base64Url.decode(padded));
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var index = 0; index < a.length; index++) {
      difference |= a.codeUnitAt(index) ^ b.codeUnitAt(index);
    }
    return difference == 0;
  }
}
