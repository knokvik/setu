import 'dart:convert';

import 'package:core_triage/core_triage.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../repo/sync_repository.dart';
import '../security/jwt.dart';

/// The pediatrician's queue and case detail (§13.3, phases.md 6a).
class CasesApi {
  CasesApi({required this.repository, DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc());

  final SyncRepository repository;
  final DateTime Function() _clock;

  /// §13.2 — clinical review is for clinicians. Enforced here, on the server,
  /// not by the dashboard hiding a button.
  static const _reviewerRoles = {WorkerRole.pediatrician, WorkerRole.phcAdmin};

  Router get router => Router()
    ..get('/', _list)
    ..get('/stats', _stats)
    ..get('/<id>', _detail)
    ..post('/<id>/review', _review);

  Future<Response> _list(Request request) async {
    final claims = _requireReviewer(request);
    if (claims is Response) return claims;

    final query = request.url.queryParameters;
    final page = int.tryParse(query['page'] ?? '') ?? 1;
    final pageSize = (int.tryParse(query['page_size'] ?? '') ?? 25).clamp(1, 100);
    final band = query['band'];
    final reviewed = switch (query['status']) {
      'NEW' => false,
      'REVIEWED' => true,
      _ => null,
    };

    final items = await repository.listCases(
      band: band,
      reviewed: reviewed,
      page: page < 1 ? 1 : page,
      pageSize: pageSize,
    );

    return _json({
      'items': items.map((item) => item.toJson()).toList(growable: false),
      'total': await repository.countCases(band: band, reviewed: reviewed),
      'page': page,
      'page_size': pageSize,
    });
  }

  /// §6a / feature 35 — counts by band and review state.
  ///
  /// The number that matters operationally is unreviewed REDs: children flagged
  /// urgent whom nobody has looked at yet.
  Future<Response> _stats(Request request) async {
    final claims = _requireReviewer(request);
    if (claims is Response) return claims;

    final byBand = <String, JsonMap>{};
    for (final band in const ['RED', 'YELLOW', 'GREEN']) {
      byBand[band] = {
        'total': await repository.countCases(band: band),
        'unreviewed': await repository.countCases(band: band, reviewed: false),
      };
    }

    return _json({
      'total': await repository.countCases(),
      'unreviewed': await repository.countCases(reviewed: false),
      'reviewed': await repository.countCases(reviewed: true),
      'by_band': byBand,
      'generated_at': _clock().toIso8601String(),
    });
  }

  Future<Response> _detail(Request request, String id) async {
    final claims = _requireReviewer(request);
    if (claims is Response) return claims;

    final assessment = await repository.findAssessment(id);
    if (assessment == null) return _problem(404, 'NOT_FOUND', 'No such assessment.');

    final patient = await repository.findPatient(assessment.patientId);
    final history = await repository.historyForPatient(assessment.patientId);
    final reviews = await repository.reviewsFor(id);

    return _json({
      'assessment_id': assessment.id,
      'band': assessment.band,
      'patient': patient?.payload,
      // The full §7.1 document: the dashboard renders negative danger-sign
      // answers and the limitations block from this, so a doctor can see what
      // was screened and found ABSENT as well as what fired (6a.3).
      'assessment': assessment.payload,
      'triage': assessment.triage,
      'referral_text': assessment.referralText,
      'worker_id': assessment.workerId,
      'device_id': assessment.deviceId,
      'created_at_device': assessment.createdAtDevice.toUtc().toIso8601String(),
      'received_at': assessment.receivedAt.toUtc().toIso8601String(),
      'supersedes_id': assessment.supersedesId,
      'history': history
          .map((item) => {
                'assessment_id': item.id,
                'band': item.band,
                'received_at': item.receivedAt.toUtc().toIso8601String(),
                'supersedes_id': item.supersedesId,
              })
          .toList(growable: false),
      'reviews': reviews.map((review) => review.toJson()).toList(growable: false),
      'flags': {
        'clock_skew': assessment.clockSkew,
        'verified': assessment.verified,
        'verified_band': assessment.verifiedBand,
        'escalated_by_worker': assessment.triage['escalated_by_worker'] == true,
        'ruleset_unknown': assessment.verified == null,
        'floored_by': assessment.triage['floored_by'] ?? const <String>[],
      },
    });
  }

  Future<Response> _review(Request request, String id) async {
    final claims = _requireReviewer(request);
    if (claims is Response) return claims;
    final reviewer = claims as JwtClaims;

    final assessment = await repository.findAssessment(id);
    if (assessment == null) return _problem(404, 'NOT_FOUND', 'No such assessment.');

    final JsonMap body;
    try {
      body = (jsonDecode(await request.readAsString()) as Map).cast<String, dynamic>();
    } on FormatException {
      return _problem(400, 'MALFORMED_JSON', 'Body is not valid JSON.');
    }

    const outcomes = {'REVIEWED', 'NEEDS_MORE_INFO', 'ESCALATED'};
    final outcome = body['outcome'] as String?;
    if (outcome == null || !outcomes.contains(outcome)) {
      return _problem(400, 'INVALID_OUTCOME', 'outcome must be one of $outcomes.');
    }

    const agreements = {'AGREE', 'SHOULD_BE_HIGHER', 'SHOULD_BE_LOWER'};
    final agreement = body['agreement'] as String?;
    if (agreement != null && !agreements.contains(agreement)) {
      return _problem(400, 'INVALID_AGREEMENT', 'agreement must be one of $agreements.');
    }

    const bands = {'RED', 'YELLOW', 'GREEN'};
    final clinicianBand = body['clinician_band'] as String?;
    if (clinicianBand != null && !bands.contains(clinicianBand)) {
      return _problem(400, 'INVALID_BAND', 'clinician_band must be one of $bands.');
    }

    final review = await repository.addReview(CaseReview(
      id: '',
      assessmentId: id,
      reviewerId: reviewer.subject,
      outcome: outcome,
      agreement: agreement,
      clinicianBand: clinicianBand,
      notes: body['notes'] as String?,
      createdAt: _clock(),
    ));

    // §15.3 — this is validation data. It is recorded and audited; it MUST NOT
    // mutate a rule or retrain anything. Rule changes go through clinical
    // sign-off and a ruleset version bump.
    await repository.recordAudit(
      action: 'CASE_REVIEWED',
      actorId: reviewer.subject,
      entityId: id,
      detail: {
        'outcome': outcome,
        'agreement': agreement,
        'clinician_band': clinicianBand,
        'engine_band': assessment.band,
        'under_triage': clinicianBand != null && _isHigher(clinicianBand, assessment.band),
      },
    );

    return Response(
      201,
      body: jsonEncode({'review_id': review.id}),
      headers: {'content-type': 'application/json'},
    );
  }

  /// The number that actually matters clinically (§15.3): the clinician put the
  /// child in a higher band than the engine did.
  static bool _isHigher(String clinicianBand, String engineBand) {
    const rank = {'GREEN': 1, 'YELLOW': 2, 'RED': 3};
    return (rank[clinicianBand] ?? 0) > (rank[engineBand] ?? 0);
  }

  Object _requireReviewer(Request request) {
    final claims = request.context['claims'] as JwtClaims?;
    if (claims == null) return _problem(401, 'UNAUTHENTICATED', 'Missing or invalid token.');
    if (!_reviewerRoles.contains(claims.role)) {
      return _problem(403, 'FORBIDDEN', 'This endpoint is for clinical reviewers.');
    }
    return claims;
  }

  static Response _json(Object body) =>
      Response.ok(jsonEncode(body), headers: {'content-type': 'application/json'});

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
