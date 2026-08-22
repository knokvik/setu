import 'package:core_referral/core_referral.dart';
import 'package:core_triage/core_triage.dart';

import 'records.dart';

/// Phase 2.3 — the persistence contract the UI and sync client code against.
///
/// Published before the implementation exists so the UI track is never blocked
/// on the storage track. Note what is deliberately absent: there is no
/// `updateAssessment` and no `deleteAssessment` anywhere in this file. SI-7 is
/// expressed as an API that cannot express the illegal operation.

abstract interface class PatientRepository {
  Stream<List<PatientRecord>> watchPatients();

  Future<PatientRecord?> findById(String id);

  /// Patients are mutable (a name or contact can be corrected). Clinical
  /// records are not — see [AssessmentRepository].
  Future<void> save(PatientRecord patient);

  /// Allocates the next human-readable code for this device, e.g. "P-1023".
  Future<String> nextLocalCode();

  /// Local search over name, local code and village. Works offline, because
  /// finding last month's patient is a field task, not a connected one.
  Stream<List<PatientRecord>> search(String query);

  /// Fuzzy duplicate detection (§12.6). Returns candidates for a human to
  /// judge; it MUST NOT merge anything on its own.
  Future<List<PatientRecord>> findPossibleDuplicates({
    required String? name,
    required int ageMonths,
    String? village,
  });
}

abstract interface class AssessmentRepository {
  /// Writes the completed assessment and its outbox row in ONE transaction
  /// (§6.3, SI-8). Called at RESULT_SHOWN with [AssessmentStatus.draftComplete]
  /// so a crash on the referral screen cannot lose a finished assessment.
  Future<void> saveDraftComplete(AssessmentRecord record);

  /// The single legal mutation of an assessment row: DRAFT_COMPLETE -> FINAL,
  /// at PERSISTED_QUEUED. Every other change must be a superseding insert.
  Future<void> markFinal(String assessmentId);

  /// SI-7 corrections: inserts a new assessment carrying `supersedes_id`.
  /// The superseded row is left exactly as it was.
  Future<void> supersede({required String supersededId, required AssessmentRecord replacement});

  Future<AssessmentRecord?> findById(String id);

  Stream<List<AssessmentRecord>> watchRecent({int limit = 50});

  Stream<List<AssessmentRecord>> watchForPatient(String patientId);

  /// Most recent finalised assessment, used to show the previous band on a
  /// follow-up encounter and to drive CMP-03.
  Future<AssessmentRecord?> latestForPatient(String patientId);

  /// Count of assessments not yet accepted by the server — the "Offline · N
  /// pending" chip (§6.4).
  Stream<int> watchPendingCount();
}

abstract interface class OutboxRepository {
  /// Rows whose `next_attempt_at` has arrived, oldest first.
  Future<List<OutboxEntry>> due(DateTime now);

  Stream<List<OutboxEntry>> watchAll();

  Future<void> markInFlight(String id);

  Future<void> markSent(String id);

  /// Schedules the next attempt with the §12.4 backoff.
  Future<void> markFailed({required String id, required String error, required DateTime nextAttemptAt});

  /// Terminal failure. The row stays visible in a "Needs attention" list —
  /// nothing is ever silently dropped (§12.4).
  Future<void> markFailedPermanent({required String id, required String error});

  Stream<List<OutboxEntry>> watchNeedsAttention();
}

abstract interface class FollowupRepository {
  Future<void> upsertAll(List<FollowupRecord> followups);

  Stream<List<FollowupRecord>> watchOpen();

  Future<void> acknowledge(String id);

  /// Closes the loop: links the follow-up to the reassessment that completed it
  /// and queues the acknowledgement for the server.
  Future<void> completeWith({required String followupId, required String assessmentId});
}

/// Priority 2 — referral tickets, issued offline.
abstract interface class TicketRepository {
  /// Issues a ticket for a completed assessment. Idempotent: a second call for
  /// the same assessment returns the ticket already issued, so a worker tapping
  /// twice never ends up with two codes for one child.
  Future<ReferralTicket> issueFor({
    required AssessmentRecord assessment,
    required PatientRecord patient,
  });

  Future<ReferralTicket?> findByAssessment(String assessmentId);

  /// Lookup by the code a person read off paper. Accepts any casing, spacing
  /// or hyphenation.
  Future<ReferralTicket?> findByShortCode(String shortCode);

  Stream<List<ReferralTicket>> watchRecent({int limit = 50});

  Future<void> updateStatus({required String ticketId, required TicketStatus status});
}

abstract interface class SyncStateRepository {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<DateTime?> lastSuccessAt();

  Future<String?> pullCursor();
}

/// Convenience façade so the UI needs one injection point rather than five.
abstract interface class ClinicalStore {
  PatientRepository get patients;
  TicketRepository get tickets;
  AssessmentRepository get assessments;
  OutboxRepository get outbox;
  FollowupRepository get followups;
  SyncStateRepository get syncState;

  /// Runs [action] in a single database transaction.
  Future<T> transaction<T>(Future<T> Function() action);
}

/// Thrown when a caller tries to rewrite clinical history through any path.
class ClinicalHistoryImmutable implements Exception {
  const ClinicalHistoryImmutable(this.message);
  final String message;
  @override
  String toString() => 'ClinicalHistoryImmutable: $message';
}

/// Thrown at startup if the database opened without encryption (§14.1).
class DatabaseNotEncrypted implements Exception {
  const DatabaseNotEncrypted(this.message);
  final String message;
  @override
  String toString() => 'DatabaseNotEncrypted: $message';
}

/// Bands that may be persisted as a completed assessment. NEEDS_MORE_INFO and
/// OUT_OF_SCOPE are routing states and are never stored as a decision (§6.3).
bool isPersistableBand(TriageBand band) => band.isDecision;
