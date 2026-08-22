import 'dart:convert';

import 'package:core_model/core_model.dart';
import 'package:http/http.dart' as http;

class DashboardApiException implements Exception {
  const DashboardApiException(this.code, this.detail, {this.statusCode});
  final String code;
  final String detail;
  final int? statusCode;

  bool get isUnauthorised => statusCode == 401;
  bool get isForbidden => statusCode == 403;

  @override
  String toString() => 'DashboardApiException($code: $detail)';
}

/// One row of the queue (§6a.2).
class CaseSummary {
  const CaseSummary({
    required this.assessmentId,
    required this.band,
    required this.receivedAt,
    required this.reviewed,
    this.patientLocalCode,
    this.ageMonths,
    this.primaryReason,
    this.clockSkew = false,
    this.verified,
    this.escalatedByWorker = false,
    this.rulesetUnknown = false,
  });

  final String assessmentId;
  final TriageBand band;
  final DateTime receivedAt;
  final bool reviewed;
  final String? patientLocalCode;
  final int? ageMonths;
  final String? primaryReason;
  final bool clockSkew;
  final bool? verified;
  final bool escalatedByWorker;
  final bool rulesetUnknown;

  /// §6b — how long an unreviewed RED has been waiting.
  Duration waitingFor(DateTime now) => now.difference(receivedAt);

  bool isOverdue(DateTime now) =>
      !reviewed && band == TriageBand.red && waitingFor(now) > const Duration(hours: 1);

  factory CaseSummary.fromJson(JsonMap json) {
    final flags = (json['flags'] as Map?)?.cast<String, dynamic>() ?? const {};
    return CaseSummary(
      assessmentId: json['assessment_id'] as String,
      band: TriageBandX.fromWire(json['band']),
      receivedAt: DateTime.parse(json['received_at'] as String).toLocal(),
      reviewed: json['reviewed'] == true,
      patientLocalCode: json['patient_local_code'] as String?,
      ageMonths: (json['age_months'] as num?)?.toInt(),
      primaryReason: json['primary_reason'] as String?,
      clockSkew: flags['clock_skew'] == true,
      verified: flags['verified'] as bool?,
      escalatedByWorker: flags['escalated_by_worker'] == true,
      rulesetUnknown: flags['ruleset_unknown'] == true,
    );
  }
}

class CaseDetail {
  const CaseDetail({
    required this.assessmentId,
    required this.document,
    required this.result,
    required this.referralText,
    required this.receivedAt,
    required this.flags,
    this.patient,
    this.history = const [],
    this.reviews = const [],
  });

  final String assessmentId;
  final ClinicalAssessmentDocument document;
  final ClinicalTriageResult result;
  final String referralText;
  final DateTime receivedAt;
  final JsonMap flags;
  final JsonMap? patient;
  final List<JsonMap> history;
  final List<JsonMap> reviews;

  bool get clockSkew => flags['clock_skew'] == true;
  bool get escalatedByWorker => flags['escalated_by_worker'] == true;
  bool get rulesetUnknown => flags['ruleset_unknown'] == true;
  bool? get verified => flags['verified'] as bool?;
  List<String> get flooredBy => ((flags['floored_by'] as List?) ?? const []).cast<String>();

  factory CaseDetail.fromJson(JsonMap json) => CaseDetail(
    assessmentId: json['assessment_id'] as String,
    document: ClinicalAssessmentDocument.fromJson(
      (json['assessment'] as Map).cast<String, dynamic>(),
    ),
    result: ClinicalTriageResult.fromJson((json['triage'] as Map).cast<String, dynamic>()),
    referralText: json['referral_text'] as String? ?? '',
    receivedAt: DateTime.parse(json['received_at'] as String).toLocal(),
    patient: (json['patient'] as Map?)?.cast<String, dynamic>(),
    flags: (json['flags'] as Map?)?.cast<String, dynamic>() ?? const {},
    history: ((json['history'] as List?) ?? const [])
        .map((raw) => (raw as Map).cast<String, dynamic>())
        .toList(growable: false),
    reviews: ((json['reviews'] as List?) ?? const [])
        .map((raw) => (raw as Map).cast<String, dynamic>())
        .toList(growable: false),
  );
}

/// Feature 35 — queue counts for the reports strip.
class CaseStats {
  const CaseStats({
    required this.total,
    required this.reviewed,
    required this.unreviewed,
    required this.byBand,
  });

  final int total;
  final int reviewed;
  final int unreviewed;

  /// band -> (total, unreviewed)
  final Map<String, ({int total, int unreviewed})> byBand;

  /// The number that matters operationally: urgent children nobody has seen.
  int get unreviewedRed => byBand['RED']?.unreviewed ?? 0;

  factory CaseStats.fromJson(JsonMap json) {
    final bands = (json['by_band'] as Map?)?.cast<String, dynamic>() ?? const {};
    return CaseStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      reviewed: (json['reviewed'] as num?)?.toInt() ?? 0,
      unreviewed: (json['unreviewed'] as num?)?.toInt() ?? 0,
      byBand: {
        for (final entry in bands.entries)
          entry.key: (
            total: ((entry.value as Map)['total'] as num?)?.toInt() ?? 0,
            unreviewed: ((entry.value as Map)['unreviewed'] as num?)?.toInt() ?? 0,
          ),
      },
    );
  }
}

class DashboardSession {
  const DashboardSession({
    required this.accessToken,
    required this.role,
    required this.workerId,
  });

  final String accessToken;
  final String role;
  final String workerId;

  bool get canReview => role == 'PEDIATRICIAN' || role == 'PHC_ADMIN';
}

class DashboardApi {
  DashboardApi({required this.baseUri, http.Client? client})
    : _http = client ?? http.Client();

  final Uri baseUri;
  final http.Client _http;

  DashboardSession? session;

  Future<DashboardSession> login({
    required String workerCode,
    required String password,
  }) async {
    final body = await _send('POST', 'api/v1/auth/login', body: {
      'worker_code': workerCode,
      'password': password,
      'device_id': 'dashboard-web',
    }, authenticated: false);

    final created = DashboardSession(
      accessToken: body['access_token'] as String,
      role: body['role'] as String,
      workerId: body['worker_id'] as String,
    );
    session = created;
    return created;
  }

  void logout() => session = null;

  Future<({List<CaseSummary> items, int total})> listCases({
    String? band,
    String? status,
    int page = 1,
    int pageSize = 25,
  }) async {
    final query = <String, String>{'page': '$page', 'page_size': '$pageSize'};
    if (band != null) query['band'] = band;
    if (status != null) query['status'] = status;

    final body = await _send('GET', 'api/v1/cases', query: query);

    return (
      items: ((body['items'] as List?) ?? const [])
          .map((raw) => CaseSummary.fromJson((raw as Map).cast<String, dynamic>()))
          .toList(growable: false),
      total: (body['total'] as num?)?.toInt() ?? 0,
    );
  }

  Future<CaseStats> stats() async => CaseStats.fromJson(await _send('GET', 'api/v1/cases/stats'));

  Future<CaseDetail> caseDetail(String id) async =>
      CaseDetail.fromJson(await _send('GET', 'api/v1/cases/$id'));

  Future<String> submitReview({
    required String assessmentId,
    required String outcome,
    String? agreement,
    String? clinicianBand,
    String? notes,
  }) async {
    final payload = <String, dynamic>{'outcome': outcome};
    if (agreement != null) payload['agreement'] = agreement;
    if (clinicianBand != null) payload['clinician_band'] = clinicianBand;
    if (notes != null && notes.isNotEmpty) payload['notes'] = notes;

    final body = await _send('POST', 'api/v1/cases/$assessmentId/review', body: payload);
    return body['review_id'] as String;
  }

  Future<JsonMap> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final token = session?.accessToken;
    if (authenticated && token == null) {
      throw const DashboardApiException('NOT_SIGNED_IN', 'Sign in first.', statusCode: 401);
    }

    final uri = baseUri.resolve(path).replace(queryParameters: query);
    final headers = {
      'content-type': 'application/json',
      if (authenticated) 'authorization': 'Bearer $token',
    };

    final http.Response response;
    try {
      response = method == 'GET'
          ? await _http.get(uri, headers: headers)
          : await _http.post(uri, headers: headers, body: jsonEncode(body ?? const {}));
    } on Exception catch (error) {
      throw DashboardApiException('UNREACHABLE', error.toString());
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return const {};
      return (jsonDecode(response.body) as Map).cast<String, dynamic>();
    }

    final problem = _tryDecode(response.body);
    throw DashboardApiException(
      problem?['title'] as String? ?? 'HTTP_${response.statusCode}',
      problem?['detail'] as String? ?? response.body,
      statusCode: response.statusCode,
    );
  }

  static JsonMap? _tryDecode(String body) {
    try {
      return (jsonDecode(body) as Map).cast<String, dynamic>();
    } on FormatException {
      return null;
    }
  }
}
