import 'package:core_triage/core_triage.dart';

/// Domain records for the persistence contract (architecture.md §7.4).
///
/// These are deliberately separate from the Drift row classes: the UI and the
/// sync client code against these, so the storage engine can change without
/// touching either.

enum SyncState { pending, synced, conflict }

extension SyncStateX on SyncState {
  String get wireName => switch (this) {
    SyncState.pending => 'PENDING',
    SyncState.synced => 'SYNCED',
    SyncState.conflict => 'CONFLICT',
  };

  static SyncState fromWire(Object? value) =>
      SyncState.values.firstWhere((state) => state.wireName == value, orElse: () => SyncState.pending);
}

enum AssessmentStatus { draftComplete, finalised }

extension AssessmentStatusX on AssessmentStatus {
  String get wireName => this == AssessmentStatus.draftComplete ? 'DRAFT_COMPLETE' : 'FINAL';

  static AssessmentStatus fromWire(Object? value) =>
      value == 'FINAL' ? AssessmentStatus.finalised : AssessmentStatus.draftComplete;
}

enum OutboxState { pending, inFlight, sent, failedPermanent }

extension OutboxStateX on OutboxState {
  String get wireName => switch (this) {
    OutboxState.pending => 'PENDING',
    OutboxState.inFlight => 'IN_FLIGHT',
    OutboxState.sent => 'SENT',
    OutboxState.failedPermanent => 'FAILED_PERMANENT',
  };

  static OutboxState fromWire(Object? value) =>
      OutboxState.values.firstWhere((state) => state.wireName == value, orElse: () => OutboxState.pending);
}

enum OutboxEntityType { patient, assessment, followupAck }

extension OutboxEntityTypeX on OutboxEntityType {
  String get wireName => switch (this) {
    OutboxEntityType.patient => 'PATIENT',
    OutboxEntityType.assessment => 'ASSESSMENT',
    OutboxEntityType.followupAck => 'FOLLOWUP_ACK',
  };

  static OutboxEntityType fromWire(Object? value) => OutboxEntityType.values
      .firstWhere((type) => type.wireName == value, orElse: () => OutboxEntityType.assessment);
}

enum FollowupStatus { newTask, acknowledged, completed }

extension FollowupStatusX on FollowupStatus {
  String get wireName => switch (this) {
    FollowupStatus.newTask => 'NEW',
    FollowupStatus.acknowledged => 'ACKNOWLEDGED',
    FollowupStatus.completed => 'COMPLETED',
  };

  static FollowupStatus fromWire(Object? value) =>
      FollowupStatus.values.firstWhere((status) => status.wireName == value, orElse: () => FollowupStatus.newTask);
}

class PatientRecord {
  const PatientRecord({
    required this.id,
    required this.localCode,
    required this.ageMonths,
    required this.sex,
    required this.createdAt,
    required this.updatedAt,
    this.name,
    this.ageIsEstimated = false,
    this.village,
    this.caregiverContact,
    this.serverId,
    this.syncState = SyncState.pending,
    this.abhaId,
    this.abhaConsentAt,
  });

  final String id;
  final String localCode;
  final String? name;
  final int ageMonths;
  final bool ageIsEstimated;
  final PatientSex sex;
  final String? village;
  final String? caregiverContact;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? serverId;
  final SyncState syncState;

  /// Optional ABHA identity. Only usable when [abhaConsentAt] is set.
  final String? abhaId;
  final DateTime? abhaConsentAt;

  /// Consent is the gate, not the presence of a number. An id recorded without
  /// a recorded consent is treated as absent everywhere it would be shown,
  /// shared or synced.
  bool get hasUsableAbha => abhaId != null && abhaId!.isNotEmpty && abhaConsentAt != null;

  /// SI-6 — the engine refuses these ages, so the UI must route them away
  /// before an assessment is ever started.
  bool get isInClinicalScope => ageMonths >= 2 && ageMonths < 60;

  /// What the worker sees when no name was recorded.
  String get displayLabel => (name == null || name!.trim().isEmpty) ? localCode : name!.trim();

  PatientRecord copyWith({
    String? name,
    int? ageMonths,
    bool? ageIsEstimated,
    PatientSex? sex,
    String? village,
    String? caregiverContact,
    DateTime? updatedAt,
    String? serverId,
    SyncState? syncState,
    String? abhaId,
    DateTime? abhaConsentAt,
  }) => PatientRecord(
    id: id,
    localCode: localCode,
    name: name ?? this.name,
    ageMonths: ageMonths ?? this.ageMonths,
    ageIsEstimated: ageIsEstimated ?? this.ageIsEstimated,
    sex: sex ?? this.sex,
    village: village ?? this.village,
    caregiverContact: caregiverContact ?? this.caregiverContact,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    serverId: serverId ?? this.serverId,
    syncState: syncState ?? this.syncState,
    abhaId: abhaId ?? this.abhaId,
    abhaConsentAt: abhaConsentAt ?? this.abhaConsentAt,
  );

  JsonMap toJson() => {
    'id': id,
    'local_code': localCode,
    'name': name,
    'age_months': ageMonths,
    'age_is_estimated': ageIsEstimated,
    'sex': sex.wireName,
    'village': village,
    'caregiver_contact': caregiverContact,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    // Only travels when consent was recorded.
    'abha_id': hasUsableAbha ? abhaId : null,
    'abha_consent_at': abhaConsentAt?.toIso8601String(),
  };
}

/// A persisted assessment: the clinical document, the engine's verdict, and the
/// referral note that was shown to the worker, kept together forever.
class AssessmentRecord {
  const AssessmentRecord({
    required this.document,
    required this.result,
    required this.referralText,
    required this.status,
  });

  final ClinicalAssessmentDocument document;
  final ClinicalTriageResult result;
  final String referralText;
  final AssessmentStatus status;

  String get id => document.assessmentId;
  String get patientId => document.patientId;
  DateTime get createdAt => document.createdAtDevice;
  TriageBand get band => result.band;
}

class OutboxEntry {
  const OutboxEntry({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.payloadJson,
    required this.attemptCount,
    required this.nextAttemptAt,
    required this.state,
    this.lastError,
  });

  final String id;
  final OutboxEntityType entityType;
  final String entityId;
  final String payloadJson;
  final int attemptCount;
  final DateTime nextAttemptAt;
  final OutboxState state;
  final String? lastError;
}

class FollowupRecord {
  const FollowupRecord({
    required this.id,
    required this.patientId,
    required this.sourceAssessmentId,
    required this.priority,
    required this.instruction,
    required this.dueBy,
    required this.status,
    this.completedByAssessmentId,
  });

  final String id;
  final String patientId;
  final String sourceAssessmentId;
  final String priority;
  final String instruction;
  final DateTime dueBy;
  final FollowupStatus status;
  final String? completedByAssessmentId;

  bool get isHighPriority => priority == 'HIGH';
  bool isOverdue(DateTime now) => status != FollowupStatus.completed && now.isAfter(dueBy);
}
