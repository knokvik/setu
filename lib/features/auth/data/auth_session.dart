/// A stored login. Nothing here is required for the clinical path: SI-8 means
/// the assessment flow must complete with no server, no token, and no network.
class AuthSession {
  const AuthSession({
    required this.workerId,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
    required this.deviceId,
    this.workerCode,
    this.workerName,
    this.email,
    this.facilityId,
    this.facilityName,
  });

  final String workerId;
  final String role;
  final String accessToken;
  final String refreshToken;
  final DateTime accessTokenExpiresAt;
  final String deviceId;
  final String? workerCode;
  final String? workerName;
  final String? email;
  final String? facilityId;
  final String? facilityName;

  /// A minute of slack so a token does not expire mid-request.
  bool isAccessTokenUsable(DateTime now) =>
      accessTokenExpiresAt.isAfter(now.add(const Duration(minutes: 1)));

  AuthSession copyWith({String? accessToken, DateTime? accessTokenExpiresAt}) => AuthSession(
    workerId: workerId,
    role: role,
    accessToken: accessToken ?? this.accessToken,
    refreshToken: refreshToken,
    accessTokenExpiresAt: accessTokenExpiresAt ?? this.accessTokenExpiresAt,
    deviceId: deviceId,
    workerCode: workerCode,
    workerName: workerName,
    email: email,
    facilityId: facilityId,
    facilityName: facilityName,
  );

  Map<String, dynamic> toJson() => {
    'worker_id': workerId,
    'role': role,
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'access_token_expires_at': accessTokenExpiresAt.toIso8601String(),
    'device_id': deviceId,
    'worker_code': workerCode,
    'worker_name': workerName,
    'email': email,
    'facility_id': facilityId,
    'facility_name': facilityName,
  };

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    workerId: json['worker_id'] as String,
    role: json['role'] as String,
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
    accessTokenExpiresAt: DateTime.parse(json['access_token_expires_at'] as String),
    deviceId: json['device_id'] as String,
    workerCode: json['worker_code'] as String?,
    workerName: json['worker_name'] as String?,
    email: json['email'] as String?,
    facilityId: json['facility_id'] as String?,
    facilityName: json['facility_name'] as String?,
  );
}

/// Why a login or refresh failed, in terms the UI can phrase plainly.
enum AuthFailure {
  invalidCredentials,
  rateLimited,
  deviceRevoked,
  notProvisioned,
  invalidInput,
  googleUnavailable,
  unreachable,
  serverError,
}

class AuthException implements Exception {
  const AuthException(this.failure, [this.detail]);
  final AuthFailure failure;
  final String? detail;

  @override
  String toString() => 'AuthException(${failure.name}${detail == null ? '' : ': $detail'})';
}
