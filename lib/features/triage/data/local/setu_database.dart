import 'package:drift/drift.dart';

part 'setu_database.g.dart';

/// Local encrypted store, architecture.md §7.4.
///
/// Three properties matter more than anything else here:
///   * SI-7 — `assessments` is append-only. Enforced by SQL triggers, not by
///     convention, so a future careless DAO cannot rewrite clinical history.
///   * SI-8 — the domain write and its outbox row share one transaction, so a
///     saved assessment is always queued and a queued row always has a record.
///   * Migrations are explicit. A destructive migration on a health-record
///     store is data loss, so it is disabled outright.

@DataClassName('PatientRow')
class Patients extends Table {
  @override
  String get tableName => 'patients';

  /// Client-generated UUID v4.
  TextColumn get id => text()();

  /// Human-readable code shown to the worker, e.g. "P-1023". Unique per device.
  TextColumn get localCode => text().named('local_code')();

  /// MAY be blank — a name is not required to triage a child.
  TextColumn get name => text().nullable()();
  IntColumn get ageMonths => integer().named('age_months')();
  BoolColumn get ageIsEstimated =>
      boolean().named('age_is_estimated').withDefault(const Constant(false))();
  TextColumn get sex => text()();
  TextColumn get village => text().nullable()();
  TextColumn get caregiverContact => text().named('caregiver_contact').nullable()();

  /// Optional ABHA number or address. Never an Aadhaar number: the locked
  /// product decision is ABHA-optional with no Aadhaar storage.
  TextColumn get abhaId => text().named('abha_id').nullable()();

  /// When the caregiver consented to recording it. Absent means no consent was
  /// captured, and the id must not be used or synced.
  IntColumn get abhaConsentAt => integer().named('abha_consent_at').nullable()();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();

  /// Filled after the first successful sync.
  TextColumn get serverId => text().named('server_id').nullable()();

  /// PENDING | SYNCED | CONFLICT
  TextColumn get syncState =>
      text().named('sync_state').withDefault(const Constant('PENDING'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// APPEND-ONLY (SI-7). The only permitted mutation is the
/// DRAFT_COMPLETE -> FINAL status flip described in §6.3.
@DataClassName('AssessmentRow')
class Assessments extends Table {
  @override
  String get tableName => 'assessments';

  TextColumn get id => text()();
  TextColumn get patientId => text().named('patient_id').references(Patients, #id)();
  TextColumn get workerId => text().named('worker_id')();

  /// INITIAL | FOLLOW_UP
  TextColumn get encounterType =>
      text().named('encounter_type').withDefault(const Constant('INITIAL'))();
  TextColumn get followupId => text().named('followup_id').nullable()();

  /// Corrections create a new row pointing at the one they replace (SI-7).
  TextColumn get supersedesId => text().named('supersedes_id').nullable()();

  /// Full ClinicalAssessment document (§7.1).
  TextColumn get payloadJson => text().named('payload_json')();

  /// Full TriageResult (§7.3).
  TextColumn get triageJson => text().named('triage_json')();

  /// Denormalised for the queue query.
  TextColumn get band => text()();
  TextColumn get referralText => text().named('referral_text')();
  IntColumn get createdAtDevice => integer().named('created_at_device')();

  /// DRAFT_COMPLETE | FINAL
  TextColumn get status => text()();

  /// SI-9 traceability.
  TextColumn get rulesetVersion => text().named('ruleset_version')();
  TextColumn get engineVersion =>
      text().named('engine_version').withDefault(const Constant('unknown'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('OutboxRow')
class Outbox extends Table {
  @override
  String get tableName => 'outbox';

  /// Equals the entity id, which makes it the server-side idempotency key.
  TextColumn get id => text()();

  /// PATIENT | ASSESSMENT | FOLLOWUP_ACK
  TextColumn get entityType => text().named('entity_type')();
  TextColumn get entityId => text().named('entity_id')();
  TextColumn get payloadJson => text().named('payload_json')();
  IntColumn get attemptCount =>
      integer().named('attempt_count').withDefault(const Constant(0))();
  IntColumn get nextAttemptAt => integer().named('next_attempt_at')();
  TextColumn get lastError => text().named('last_error').nullable()();

  /// PENDING | IN_FLIGHT | SENT | FAILED_PERMANENT
  TextColumn get state => text().withDefault(const Constant('PENDING'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('FollowupRow')
class Followups extends Table {
  @override
  String get tableName => 'followups';

  TextColumn get id => text()();
  TextColumn get patientId => text().named('patient_id')();
  TextColumn get sourceAssessmentId => text().named('source_assessment_id')();

  /// HIGH | NORMAL
  TextColumn get priority => text().withDefault(const Constant('NORMAL'))();
  TextColumn get instruction => text()();
  IntColumn get dueBy => integer().named('due_by')();

  /// NEW | ACKNOWLEDGED | COMPLETED
  TextColumn get status => text().withDefault(const Constant('NEW'))();
  TextColumn get completedByAssessmentId =>
      text().named('completed_by_assessment_id').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SyncStateRow')
class SyncStateEntries extends Table {
  @override
  String get tableName => 'sync_state';

  /// "pull_cursor", "last_success_at", "clock_skew_ms", ...
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}


/// Referral tickets (Priority 2). Issued offline the moment a band is shown,
/// and readable without any network for as long as the phone survives.
@DataClassName('TicketRow')
class ReferralTickets extends Table {
  @override
  String get tableName => 'referral_tickets';

  TextColumn get id => text()();

  /// Human-readable, checksummed, unique per device.
  TextColumn get shortCode => text().named('short_code')();
  TextColumn get assessmentId => text().named('assessment_id')();
  TextColumn get patientId => text().named('patient_id')();
  TextColumn get band => text()();
  IntColumn get issuedAt => integer().named('issued_at')();
  TextColumn get patientLocalCode => text().named('patient_local_code').nullable()();
  IntColumn get ageMonths => integer().named('age_months').nullable()();
  TextColumn get sex => text().withDefault(const Constant('UNKNOWN'))();
  TextColumn get primaryRuleId => text().named('primary_rule_id').nullable()();

  /// ISSUED | PRESENTED | SEEN | CLOSED
  TextColumn get status => text().withDefault(const Constant('ISSUED'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Raised when something attempts to rewrite clinical history.
class AppendOnlyViolation implements Exception {
  const AppendOnlyViolation(this.message);
  final String message;
  @override
  String toString() => 'AppendOnlyViolation: $message';
}

@DriftDatabase(
  tables: [Patients, Assessments, Outbox, Followups, SyncStateEntries, ReferralTickets],
)
class SetuDatabase extends _$SetuDatabase {
  SetuDatabase(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createIndices();
      await _createAppendOnlyTriggers();
    },
    // Stepwise and explicit. `destructiveFallback` is deliberately NOT used:
    // dropping a table of health records to fix a schema mismatch is data loss.
    onUpgrade: (migrator, from, to) async {
      for (var version = from; version < to; version++) {
        final step = _migrationSteps[version];
        if (step == null) {
          throw StateError(
            'No migration registered from schema v$version to v${version + 1}. '
            'Write an explicit migration; destructive migration is disabled.',
          );
        }
        await step(migrator, this);
      }
      await _createIndices();
      await _createAppendOnlyTriggers();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      if (details.wasCreated || details.hadUpgrade) {
        await _createAppendOnlyTriggers();
      }
    },
  );

  /// Explicit, stepwise migrations keyed by the schema version they upgrade
  /// FROM. Adding a schema version means adding an entry here; there is no
  /// destructive fallback to paper over a missing one.
  static final Map<int, Future<void> Function(Migrator, SetuDatabase)> _migrationSteps = {
    // v1 -> v2: referral tickets (Priority 2). Additive, so existing clinical
    // rows are untouched.
    1: (migrator, database) => migrator.createTable(database.referralTickets),
    // v2 -> v3: optional ABHA identity with explicit consent (Priority 3).
    2: (migrator, database) async {
      await migrator.addColumn(database.patients, database.patients.abhaId);
      await migrator.addColumn(database.patients, database.patients.abhaConsentAt);
    },
  };

  /// §7.4 — indices the queue and drain queries depend on.
  Future<void> _createIndices() async {
    const statements = [
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_patients_local_code ON patients (local_code)',
      'CREATE INDEX IF NOT EXISTS idx_assessments_patient_created '
          'ON assessments (patient_id, created_at_device DESC)',
      'CREATE INDEX IF NOT EXISTS idx_assessments_band_status ON assessments (band, status)',
      'CREATE INDEX IF NOT EXISTS idx_outbox_state_next ON outbox (state, next_attempt_at)',
      'CREATE INDEX IF NOT EXISTS idx_followups_status_due ON followups (status, due_by)',
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_tickets_short_code ON referral_tickets (short_code)',
      'CREATE INDEX IF NOT EXISTS idx_tickets_assessment ON referral_tickets (assessment_id)',
    ];
    for (final statement in statements) {
      await customStatement(statement);
    }
  }

  /// SI-7 enforced in SQL rather than in review comments.
  ///
  /// Clinical content is frozen at insert. The single legal update is the
  /// DRAFT_COMPLETE -> FINAL flip from §6.3; everything else aborts, including
  /// every DELETE.
  Future<void> _createAppendOnlyTriggers() async {
    await customStatement('DROP TRIGGER IF EXISTS assessments_append_only');
    await customStatement('DROP TRIGGER IF EXISTS assessments_no_delete');

    await customStatement('''
      CREATE TRIGGER assessments_append_only
      BEFORE UPDATE ON assessments
      FOR EACH ROW
      WHEN OLD.payload_json      IS NOT NEW.payload_json
        OR OLD.triage_json       IS NOT NEW.triage_json
        OR OLD.band              IS NOT NEW.band
        OR OLD.referral_text     IS NOT NEW.referral_text
        OR OLD.patient_id        IS NOT NEW.patient_id
        OR OLD.worker_id         IS NOT NEW.worker_id
        OR OLD.encounter_type    IS NOT NEW.encounter_type
        OR OLD.supersedes_id     IS NOT NEW.supersedes_id
        OR OLD.created_at_device IS NOT NEW.created_at_device
        OR OLD.ruleset_version   IS NOT NEW.ruleset_version
        OR OLD.engine_version    IS NOT NEW.engine_version
        OR NOT (OLD.status = 'DRAFT_COMPLETE' AND NEW.status = 'FINAL')
      BEGIN
        SELECT RAISE(ABORT, 'assessments are append-only (SI-7): correct a record by inserting a superseding assessment');
      END
    ''');

    await customStatement('''
      CREATE TRIGGER assessments_no_delete
      BEFORE DELETE ON assessments
      FOR EACH ROW
      BEGIN
        SELECT RAISE(ABORT, 'assessments cannot be deleted (SI-7)');
      END
    ''');
  }
}
