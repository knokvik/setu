import 'package:core_triage/core_triage.dart';

import 'sync_cursor.dart';
import 'sync_repository.dart';

/// Reference implementation used by the test suite and local development.
///
/// It enforces the same invariants the SQL schema does — most importantly that
/// an assessment is written once and never rewritten (SI-7).
class InMemorySyncRepository implements SyncRepository {
  final Map<String, WorkerAccount> workers = {};
  final Map<String, StoredAssessment> assessments = {};
  final Map<String, StoredPatient> patients = {};
  final Set<String> revokedDevices = {};
  final List<JsonMap> auditLog = [];
  final List<({String followupId, String assessmentId})> followupAcks = [];
  final Map<String, ServerFollowup> followups = {};

  @override
  Future<WorkerAccount?> findWorkerByCode(String code) async {
    for (final worker in workers.values) {
      if (worker.code == code) return worker;
    }
    return null;
  }

  @override
  Future<StoredAssessment?> findAssessment(String id) async => assessments[id];

  @override
  Future<StoredAssessment> upsertAssessment(StoredAssessment assessment) async {
    // §12.3 idempotency: a repeat is the original, unchanged.
    final existing = assessments[assessment.id];
    if (existing != null) return existing;
    assessments[assessment.id] = assessment;
    return assessment;
  }

  @override
  Future<StoredPatient?> findPatient(String id) async => patients[id];

  @override
  Future<StoredPatient> upsertPatient(StoredPatient patient) async {
    final existing = patients[patient.id];
    if (existing == null) {
      patients[patient.id] = patient;
      return patient;
    }
    // §12.5 — demographics are field-level last-write-wins by RECEIPT order,
    // because device clocks in the field are unreliable.
    if (patient.receivedAt.isBefore(existing.receivedAt)) return existing;
    patients[patient.id] = patient;
    return patient;
  }

  @override
  Future<List<StoredPatient>> findDuplicateCandidates(JsonMap payload) async {
    final name = (payload['name'] as String?)?.trim().toLowerCase();
    final age = (payload['age_months'] as num?)?.toInt();
    final village = payload['village'] as String?;
    if (name == null || name.isEmpty || age == null) return const [];

    return patients.values.where((candidate) {
      if (candidate.id == payload['id']) return false;
      final theirName = (candidate.payload['name'] as String?)?.trim().toLowerCase();
      final theirAge = (candidate.payload['age_months'] as num?)?.toInt();
      if (theirName != name || theirAge == null) return false;
      if ((theirAge - age).abs() > 2) return false;
      final theirVillage = candidate.payload['village'] as String?;
      if (village != null && theirVillage != null && village != theirVillage) return false;
      return true;
    }).toList(growable: false);
  }

  @override
  Future<void> acknowledgeFollowup({required String followupId, required String assessmentId}) async {
    followupAcks.add((followupId: followupId, assessmentId: assessmentId));
    final existing = followups[followupId];
    if (existing != null) {
      followups[followupId] = ServerFollowup(
        id: existing.id,
        patientId: existing.patientId,
        sourceAssessmentId: existing.sourceAssessmentId,
        priority: existing.priority,
        instruction: existing.instruction,
        dueBy: existing.dueBy,
        status: 'COMPLETED',
        updatedAt: DateTime.now().toUtc(),
        assignedWorkerId: existing.assignedWorkerId,
      );
    }
  }

  @override
  Future<PullPage> pullForWorker({
    required String workerId,
    String? cursor,
    int limit = 100,
  }) async {
    final since = SyncCursor.decode(cursor);

    final mine = followups.values
        .where((followup) =>
            followup.assignedWorkerId == null || followup.assignedWorkerId == workerId)
        .where((followup) => since == null || _isAfter(followup, since))
        .toList()
      ..sort(_byUpdatedThenId);

    final page = mine.take(limit).toList(growable: false);
    return PullPage(
      followups: page,
      nextCursor: page.isEmpty
          ? cursor
          : SyncCursor.encode(page.last.updatedAt, page.last.id),
    );
  }

  static bool _isAfter(ServerFollowup followup, ({DateTime updatedAt, String id}) since) {
    final comparison = followup.updatedAt.compareTo(since.updatedAt);
    if (comparison != 0) return comparison > 0;
    return followup.id.compareTo(since.id) > 0;
  }

  static int _byUpdatedThenId(ServerFollowup a, ServerFollowup b) {
    final comparison = a.updatedAt.compareTo(b.updatedAt);
    return comparison != 0 ? comparison : a.id.compareTo(b.id);
  }

  @override
  Future<void> recordAudit({
    required String action,
    required String actorId,
    required String entityId,
    JsonMap? detail,
  }) async {
    auditLog.add({
      'action': action,
      'actor_id': actorId,
      'entity_id': entityId,
      'detail': detail,
      'at': DateTime.now().toUtc().toIso8601String(),
    });
  }

final Map<String, CaseReview> reviews = {};
  int _reviewCounter = 0;

  /// §6a.2 — RED first, then oldest by receipt. A pediatrician opening the
  /// queue must see the sickest child at the top, and within a band the one
  /// who has been waiting longest.
  static const _bandRank = {'RED': 0, 'YELLOW': 1, 'GREEN': 2};

  List<StoredAssessment> _filtered({String? band, bool? reviewed}) {
    final reviewedIds = reviews.values.map((review) => review.assessmentId).toSet();
    return assessments.values.where((assessment) {
      if (band != null && assessment.band != band) return false;
      if (reviewed != null && reviewedIds.contains(assessment.id) != reviewed) return false;
      return true;
    }).toList()
      ..sort((a, b) {
        final rank = (_bandRank[a.band] ?? 9).compareTo(_bandRank[b.band] ?? 9);
        return rank != 0 ? rank : a.receivedAt.compareTo(b.receivedAt);
      });
  }

  @override
  Future<List<CaseSummaryRow>> listCases({
    String? band,
    bool? reviewed,
    int page = 1,
    int pageSize = 25,
  }) async {
    final reviewedIds = reviews.values.map((review) => review.assessmentId).toSet();
    final all = _filtered(band: band, reviewed: reviewed);
    final start = ((page - 1) * pageSize).clamp(0, all.length);
    final end = (start + pageSize).clamp(0, all.length);

    return all.sublist(start, end).map((assessment) {
      final patient = patients[assessment.patientId];
      final fired = (assessment.triage['fired_rules'] as List?) ?? const [];
      return CaseSummaryRow(
        assessmentId: assessment.id,
        band: assessment.band,
        receivedAt: assessment.receivedAt,
        createdAtDevice: assessment.createdAtDevice,
        patientId: assessment.patientId,
        patientLocalCode: patient?.payload['local_code'] as String?,
        ageMonths: ((assessment.payload['patient'] as Map?)?['age_months'] as num?)?.toInt(),
        primaryReason: fired.isEmpty ? null : (fired.first as Map)['reason_text'] as String?,
        reviewed: reviewedIds.contains(assessment.id),
        clockSkew: assessment.clockSkew,
        verified: assessment.verified,
        escalatedByWorker: assessment.triage['escalated_by_worker'] == true,
        rulesetKnown: assessment.verified != null,
      );
    }).toList(growable: false);
  }

  @override
  Future<int> countCases({String? band, bool? reviewed}) async =>
      _filtered(band: band, reviewed: reviewed).length;

  @override
  Future<List<StoredAssessment>> historyForPatient(String patientId) async =>
      assessments.values.where((assessment) => assessment.patientId == patientId).toList()
        ..sort((a, b) => a.receivedAt.compareTo(b.receivedAt));

  @override
  Future<List<CaseReview>> reviewsFor(String assessmentId) async =>
      reviews.values.where((review) => review.assessmentId == assessmentId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<CaseReview> addReview(CaseReview review) async {
    final id = 'review-${++_reviewCounter}';
    final stored = CaseReview(
      id: id,
      assessmentId: review.assessmentId,
      reviewerId: review.reviewerId,
      outcome: review.outcome,
      agreement: review.agreement,
      clinicianBand: review.clinicianBand,
      notes: review.notes,
      createdAt: review.createdAt,
    );
    reviews[id] = stored;
    return stored;
  }

  @override
  Future<bool> isDeviceRevoked(String deviceId) async => revokedDevices.contains(deviceId);

  @override
  Future<void> touchDevice({
    required String deviceId,
    required String workerId,
    String? appVersion,
  }) async {}

  void seedWorker(WorkerAccount worker) => workers[worker.id] = worker;
}
