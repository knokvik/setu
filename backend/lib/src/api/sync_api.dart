import 'dart:convert';

import 'package:core_triage/core_triage.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../repo/sync_repository.dart';
import '../security/jwt.dart';

/// §13.3 batch limits. Oversize is rejected as non-retryable, because retrying
/// it forever would never succeed and would hide a real client bug.
const maxBatchItems = 25;
const maxBatchBytes = 2 * 1024 * 1024;

/// §12.5 — beyond this the record is tagged for a dashboard caution icon.
const clockSkewThreshold = Duration(minutes: 10);

class SyncApi {
  SyncApi({
    required this.repository,
    required this.ruleset,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  final SyncRepository repository;

  /// §13.5 — the server holds the same ruleset and re-runs it. Disagreement is
  /// recorded, never silently corrected: the device's band is what the worker
  /// acted on.
  final RuleSet ruleset;
  final DateTime Function() _clock;

  Router get router => Router()
    ..post('/batch', _handleBatch)
    ..get('/pull', _handlePull);

  Future<Response> _handleBatch(Request request) async {
    final claims = request.context['claims'] as JwtClaims?;
    if (claims == null) return _problem(401, 'UNAUTHENTICATED', 'Missing or invalid token.');

    final body = await request.readAsString();
    if (body.length > maxBatchBytes) {
      return _problem(413, 'PAYLOAD_TOO_LARGE', 'Batch exceeds 2 MB.', retryable: false);
    }

    final JsonMap json;
    try {
      json = (jsonDecode(body) as Map).cast<String, dynamic>();
    } on FormatException {
      return _problem(400, 'MALFORMED_JSON', 'Body is not valid JSON.', retryable: false);
    }

    final deviceId = json['device_id'] as String? ?? claims.deviceId;
    if (await repository.isDeviceRevoked(deviceId)) {
      return _problem(403, 'DEVICE_REVOKED', 'This device has been revoked.', retryable: false);
    }

    final items = (json['items'] as List?) ?? const [];
    if (items.length > maxBatchItems) {
      return _problem(413, 'TOO_MANY_ITEMS', 'At most $maxBatchItems items per batch.',
          retryable: false);
    }

    await repository.touchDevice(
      deviceId: deviceId,
      workerId: claims.subject,
      appVersion: request.headers['x-app-version'],
    );

    final results = <JsonMap>[];
    for (final raw in items) {
      final item = (raw as Map).cast<String, dynamic>();
      results.add(await _handleItem(item, claims: claims, deviceId: deviceId));
    }

    return Response.ok(
      jsonEncode({'results': results, 'server_time': _clock().toIso8601String()}),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<JsonMap> _handleItem(
    JsonMap item, {
    required JwtClaims claims,
    required String deviceId,
  }) async {
    final id = item['id'] as String?;
    if (id == null || id.isEmpty) {
      return _itemError('unknown', 'MISSING_ID', 'Item has no id.', retryable: false);
    }

    try {
      return switch (item['type']) {
        'ASSESSMENT' => await _acceptAssessment(item, id, claims, deviceId),
        'PATIENT' => await _acceptPatient(item, id, claims),
        'FOLLOWUP_ACK' => await _acceptFollowupAck(item, id, claims),
        _ => _itemError(id, 'UNKNOWN_TYPE', 'Unsupported item type ${item['type']}.',
            retryable: false),
      };
    } on FormatException catch (error) {
      return _itemError(id, 'MALFORMED_PAYLOAD', error.message, retryable: false);
    }
  }

  Future<JsonMap> _acceptAssessment(
    JsonMap item,
    String id,
    JwtClaims claims,
    String deviceId,
  ) async {
    final payload = (item['payload'] as Map?)?.cast<String, dynamic>();
    final triage = (item['triage'] as Map?)?.cast<String, dynamic>();
    if (payload == null || triage == null) {
      return _itemError(id, 'MALFORMED_PAYLOAD', 'Assessment needs payload and triage.',
          retryable: false);
    }

    final schemaVersion = payload['schema_version'] as String?;
    if (schemaVersion != ClinicalAssessmentDocument.schemaVersion) {
      return _itemError(id, 'SCHEMA_VERSION_UNSUPPORTED',
          'Server supports schema ${ClinicalAssessmentDocument.schemaVersion}, got $schemaVersion.',
          retryable: false);
    }

    // §12.3 — a repeat returns the original, unchanged.
    final existing = await repository.findAssessment(id);
    if (existing != null) {
      return {'id': id, 'status': 'ACCEPTED', 'server_id': existing.id, 'duplicate': true};
    }

    final document = ClinicalAssessmentDocument.fromJson(payload);
    final receivedAt = _clock();
    final skew = receivedAt.difference(document.createdAtDevice.toUtc()).abs();

    final verification = _verify(document, triage);

    final stored = await repository.upsertAssessment(StoredAssessment(
      id: id,
      patientId: document.patientId,
      workerId: claims.subject,
      deviceId: deviceId,
      payload: payload,
      triage: triage,
      referralText: item['referral_text'] as String? ?? '',
      band: triage['band'] as String? ?? 'UNKNOWN',
      createdAtDevice: document.createdAtDevice,
      receivedAt: receivedAt,
      supersedesId: document.supersedesId,
      clockSkew: skew > clockSkewThreshold,
      verified: verification.agrees,
      verifiedBand: verification.band,
    ));

    await repository.recordAudit(
      action: 'ASSESSMENT_RECEIVED',
      actorId: claims.subject,
      entityId: id,
      detail: {
        'band': stored.band,
        'verified': verification.agrees,
        'verified_band': verification.band,
        'clock_skew': stored.clockSkew,
      },
    );

    return {
      'id': id,
      'status': 'ACCEPTED',
      'server_id': stored.id,
      'duplicate': false,
      'verified': verification.agrees,
      'clock_skew': stored.clockSkew,
    };
  }

  /// §13.5 — re-run the same deterministic engine on the same inputs.
  ///
  /// A mismatch means the device and server disagree about a clinical decision,
  /// which is a defect worth surfacing on the dashboard. The stored band is
  /// still the device's: that is what the worker saw and acted on.
  ({bool? agrees, String? band}) _verify(ClinicalAssessmentDocument document, JsonMap triage) {
    final claimedRuleset = triage['ruleset_version'];
    if (claimedRuleset != ruleset.version) {
      // Different ruleset: not comparable, and not a defect.
      return (agrees: null, band: null);
    }
    try {
      final recomputed = TriageEngine.evaluate(
        assessment: document.toEngineAssessment(),
        ruleset: ruleset,
      );
      return (agrees: recomputed.band.wireName == triage['band'], band: recomputed.band.wireName);
    } on EngineInvariantViolation {
      return (agrees: false, band: null);
    }
  }

  Future<JsonMap> _acceptPatient(JsonMap item, String id, JwtClaims claims) async {
    final payload = (item['payload'] as Map?)?.cast<String, dynamic>();
    if (payload == null) {
      return _itemError(id, 'MALFORMED_PAYLOAD', 'Patient needs a payload.', retryable: false);
    }

    final duplicates = await repository.findDuplicateCandidates({...payload, 'id': id});
    final stored = await repository.upsertPatient(StoredPatient(
      id: id,
      payload: payload,
      receivedAt: _clock(),
      // Flagged for a human. §12.5 forbids auto-merging patient identities.
      possibleDuplicateOf: duplicates.isEmpty ? null : duplicates.first.id,
    ));

    return {
      'id': id,
      'status': 'ACCEPTED',
      'server_id': stored.id,
      'duplicate': false,
      if (duplicates.isNotEmpty)
        'possible_duplicate_of': duplicates.map((candidate) => candidate.id).toList(),
    };
  }

  Future<JsonMap> _acceptFollowupAck(JsonMap item, String id, JwtClaims claims) async {
    final followupId = item['followup_id'] as String?;
    if (followupId == null) {
      return _itemError(id, 'MALFORMED_PAYLOAD', 'Acknowledgement needs followup_id.',
          retryable: false);
    }
    await repository.acknowledgeFollowup(
      followupId: followupId,
      assessmentId: item['completed_by_assessment_id'] as String? ?? '',
    );
    return {'id': id, 'status': 'ACCEPTED', 'server_id': followupId, 'duplicate': false};
  }

  Future<Response> _handlePull(Request request) async {
    final claims = request.context['claims'] as JwtClaims?;
    if (claims == null) return _problem(401, 'UNAUTHENTICATED', 'Missing or invalid token.');

    final requested = int.tryParse(request.url.queryParameters['limit'] ?? '') ?? 100;
    final page = await repository.pullForWorker(
      workerId: claims.subject,
      cursor: request.url.queryParameters['cursor'],
      limit: requested.clamp(1, 200),
    );

    return Response.ok(
      jsonEncode({
        'followups': page.followups.map((followup) => followup.toJson()).toList(growable: false),
        'info_requests': page.infoRequests,
        'reviews': page.reviews,
        'next_cursor': page.nextCursor,
      }),
      headers: {'content-type': 'application/json'},
    );
  }

  static JsonMap _itemError(String id, String code, String detail, {bool retryable = true}) => {
    'id': id,
    'status': 'REJECTED',
    'error': {'code': code, 'detail': detail, 'retryable': retryable},
  };

  /// RFC-7807, as §13.3 requires.
  static Response _problem(int status, String code, String detail, {bool retryable = true}) =>
      Response(
        status,
        body: jsonEncode({
          'type': 'about:blank',
          'title': code,
          'status': status,
          'detail': detail,
          'retryable': retryable,
        }),
        headers: {'content-type': 'application/problem+json'},
      );
}
