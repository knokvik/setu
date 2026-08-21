import 'package:core_triage/core_triage.dart';

import '../security/jwt.dart';

/// A stored assessment, as the server holds it.
class StoredAssessment {
  const StoredAssessment({
    required this.id,
    required this.patientId,
    required this.workerId,
    required this.deviceId,
    required this.payload,
    required this.triage,
    required this.referralText,
    required this.band,
    required this.createdAtDevice,
    required this.receivedAt,
    this.supersedesId,
    this.clockSkew = false,
    this.verified,
    this.verifiedBand,
  });

  final String id;
  final String patientId;
  final String workerId;
  final String deviceId;
  final JsonMap payload;
  final JsonMap triage;
  final String referralText;
  final String band;
  final DateTime createdAtDevice;

  /// §12.5 — all ordering uses this, never the device clock.
  final DateTime receivedAt;
  final String? supersedesId;

  /// §12.5 — set when |device − server| > 10 minutes.
  final bool clockSkew;

  /// §13.5 — did the server's re-run agree with the device?
  final bool? verified;
  final String? verifiedBand;
}

class StoredPatient {
  const StoredPatient({
    required this.id,
    required this.payload,
    required this.receivedAt,
    this.possibleDuplicateOf,
  });

  final String id;
  final JsonMap payload;
  final DateTime receivedAt;
  final String? possibleDuplicateOf;
}

class WorkerAccount {
  const WorkerAccount({
    required this.id,
    required this.code,
    required this.name,
    required this.role,
    required this.passwordHash,
    this.phcId,
    this.active = true,
  });

  final String id;
  final String code;
  final String name;
  final WorkerRole role;
  final String passwordHash;
  final String? phcId;
  final bool active;
}

/// A row in the pediatrician's queue (§6a.2).
class CaseSummaryRow {
  const CaseSummaryRow({
    required this.assessmentId,
    required this.band,
    required this.receivedAt,
    required this.createdAtDevice,
    required this.patientId,
    required this.reviewed,
    this.patientLocalCode,
    this.ageMonths,
    this.primaryReason,
    this.clockSkew = false,
    this.verified,
    this.escalatedByWorker = false,
    this.rulesetKnown = true,
  });

  final String assessmentId;
  final String band;
  final DateTime receivedAt;
  final DateTime createdAtDevice;
  final String patientId;
  final bool reviewed;
  final String? patientLocalCode;
  final int? ageMonths;
  final String? primaryReason;

  /// §6b caution banners.
  final bool clockSkew;
  final bool? verified;
  final bool escalatedByWorker;
  final bool rulesetKnown;

  JsonMap toJson() => {
    'assessment_id': assessmentId,
    'band': band,
    'received_at': receivedAt.toUtc().toIso8601String(),
    'created_at_device': createdAtDevice.toUtc().toIso8601String(),
    'patient_id': patientId,
    'patient_local_code': patientLocalCode,
    'age_months': ageMonths,
    'primary_reason': primaryReason,
    'reviewed': reviewed,
    'flags': {
      'clock_skew': clockSkew,
      'verified': verified,
      'escalated_by_worker': escalatedByWorker,
      'ruleset_unknown': !rulesetKnown,
    },
  };
}

class CaseReview {
  const CaseReview({
    required this.id,
    required this.assessmentId,
    required this.reviewerId,
    required this.outcome,
    required this.createdAt,
    this.agreement,
    this.clinicianBand,
    this.notes,
  });

  final String id;
  final String assessmentId;
  final String reviewerId;
  final String outcome;
  final DateTime createdAt;

  /// §15.3 — validation data. MUST NOT drive automatic rule changes.
  final String? agreement;
  final String? clinicianBand;
  final String? notes;

  JsonMap toJson() => {
    'review_id': id,
    'assessment_id': assessmentId,
    'reviewer_id': reviewerId,
    'outcome': outcome,
    'agreement': agreement,
    'clinician_band': clinicianBand,
    'notes': notes,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

/// A follow-up task the server owns and the device pulls down (§12.5).
class ServerFollowup {
  const ServerFollowup({
    required this.id,
    required this.patientId,
    required this.sourceAssessmentId,
    required this.priority,
    required this.instruction,
    required this.dueBy,
    required this.status,
    required this.updatedAt,
    this.assignedWorkerId,
  });

  final String id;
  final String patientId;
  final String sourceAssessmentId;
  final String priority;
  final String instruction;
  final DateTime dueBy;
  final String status;
  final DateTime updatedAt;
  final String? assignedWorkerId;

  JsonMap toJson() => {
    'id': id,
    'patient_id': patientId,
    'source_assessment_id': sourceAssessmentId,
    'priority': priority,
    'instruction': instruction,
    'due_by': dueBy.toUtc().toIso8601String(),
    'status': status,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}

/// One page of `GET /sync/pull` (§12.4).
class PullPage {
  const PullPage({
    this.followups = const [],
    this.infoRequests = const [],
    this.reviews = const [],
    this.nextCursor,
  });

  final List<ServerFollowup> followups;
  final List<JsonMap> infoRequests;
  final List<JsonMap> reviews;

  /// Opaque and server-generated. §12.4 forbids deriving it from a client
  /// clock, because device clocks in the field are unreliable.
  final String? nextCursor;

  bool get isEmpty => followups.isEmpty && infoRequests.isEmpty && reviews.isEmpty;
}

/// The persistence contract the API codes against, so the handlers can be
/// tested without a database and the Postgres implementation can be swapped in.
abstract interface class SyncRepository {
  Future<WorkerAccount?> findWorkerByCode(String code);

  Future<StoredAssessment?> findAssessment(String id);

  /// MUST be a no-op returning the original when [assessment] already exists
  /// (§12.3). Never a second row, never a 409.
  Future<StoredAssessment> upsertAssessment(StoredAssessment assessment);

  Future<StoredPatient?> findPatient(String id);

  Future<StoredPatient> upsertPatient(StoredPatient patient);

  /// §12.5 — candidates for a human to merge. MUST NOT auto-merge.
  Future<List<StoredPatient>> findDuplicateCandidates(JsonMap payload);

  Future<void> acknowledgeFollowup({required String followupId, required String assessmentId});

  /// §12.4 — everything addressed to this worker since [cursor], ordered by
  /// server update time so a device that misses a window catches up exactly
  /// once.
  Future<PullPage> pullForWorker({
    required String workerId,
    String? cursor,
    int limit = 100,
  });

  Future<void> recordAudit({
    required String action,
    required String actorId,
    required String entityId,
    JsonMap? detail,
  });

  /// §6a.2 — the queue. RED first, then oldest by SERVER receipt time.
  Future<List<CaseSummaryRow>> listCases({
    String? band,
    bool? reviewed,
    int page = 1,
    int pageSize = 25,
  });

  Future<int> countCases({String? band, bool? reviewed});

  Future<List<StoredAssessment>> historyForPatient(String patientId);

  Future<List<CaseReview>> reviewsFor(String assessmentId);

  Future<CaseReview> addReview(CaseReview review);

  Future<bool> isDeviceRevoked(String deviceId);

  Future<void> touchDevice({required String deviceId, required String workerId, String? appVersion});
}
