import 'dart:convert';

import 'package:core_triage/core_triage.dart';
import 'package:drift/drift.dart';

import '../../domain/records.dart';
import '../../domain/repositories.dart';
import 'setu_database.dart';

/// Drift-backed implementation of the Phase 2 persistence contract.
class DriftClinicalStore implements ClinicalStore {
  DriftClinicalStore(this.database)
    : patients = _PatientRepository(database),
      assessments = _AssessmentRepository(database),
      outbox = _OutboxRepository(database),
      followups = _FollowupRepository(database),
      syncState = _SyncStateRepository(database);

  final SetuDatabase database;

  @override
  final PatientRepository patients;
  @override
  final AssessmentRepository assessments;
  @override
  final OutboxRepository outbox;
  @override
  final FollowupRepository followups;
  @override
  final SyncStateRepository syncState;

  @override
  Future<T> transaction<T>(Future<T> Function() action) => database.transaction(action);

  Future<void> close() => database.close();
}

int _epoch(DateTime time) => time.toUtc().millisecondsSinceEpoch;
DateTime _time(int epoch) => DateTime.fromMillisecondsSinceEpoch(epoch, isUtc: true).toLocal();

class _PatientRepository implements PatientRepository {
  _PatientRepository(this._db);

  final SetuDatabase _db;

  @override
  Stream<List<PatientRecord>> watchPatients() =>
      (_db.select(_db.patients)..orderBy([(table) => OrderingTerm.desc(table.updatedAt)]))
          .watch()
          .map((rows) => rows.map(_toRecord).toList(growable: false));

  @override
  Future<PatientRecord?> findById(String id) async {
    final row = await (_db.select(_db.patients)..where((table) => table.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toRecord(row);
  }

  @override
  Future<void> save(PatientRecord patient) => _db.into(_db.patients).insertOnConflictUpdate(
    PatientsCompanion.insert(
      id: patient.id,
      localCode: patient.localCode,
      name: Value(patient.name),
      ageMonths: patient.ageMonths,
      ageIsEstimated: Value(patient.ageIsEstimated),
      sex: patient.sex.wireName,
      village: Value(patient.village),
      caregiverContact: Value(patient.caregiverContact),
      createdAt: _epoch(patient.createdAt),
      updatedAt: _epoch(patient.updatedAt),
      serverId: Value(patient.serverId),
      syncState: Value(patient.syncState.wireName),
    ),
  );

  @override
  Future<String> nextLocalCode() async {
    final countExpression = _db.patients.id.count();
    final query = _db.selectOnly(_db.patients)..addColumns([countExpression]);
    final count = await query.map((row) => row.read(countExpression) ?? 0).getSingle();
    return 'P-${(1000 + count + 1)}';
  }

  @override
  Future<List<PatientRecord>> findPossibleDuplicates({
    required String? name,
    required int ageMonths,
    String? village,
  }) async {
    // Deliberately conservative and deliberately non-destructive: this returns
    // candidates for a human to look at. Nothing here merges anything (§12.6).
    final rows = await (_db.select(_db.patients)
          ..where((table) => table.ageMonths.isBetweenValues(ageMonths - 2, ageMonths + 2)))
        .get();

    final needle = _normalise(name);
    return rows
        .map(_toRecord)
        .where((candidate) {
          if (village != null && candidate.village != null && candidate.village != village) return false;
          if (needle.isEmpty) return false;
          return _normalise(candidate.name) == needle;
        })
        .toList(growable: false);
  }

  static String _normalise(String? value) => (value ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static PatientRecord _toRecord(PatientRow row) => PatientRecord(
    id: row.id,
    localCode: row.localCode,
    name: row.name,
    ageMonths: row.ageMonths,
    ageIsEstimated: row.ageIsEstimated,
    sex: PatientSexX.fromWire(row.sex),
    village: row.village,
    caregiverContact: row.caregiverContact,
    createdAt: _time(row.createdAt),
    updatedAt: _time(row.updatedAt),
    serverId: row.serverId,
    syncState: SyncStateX.fromWire(row.syncState),
  );
}

class _AssessmentRepository implements AssessmentRepository {
  _AssessmentRepository(this._db);

  final SetuDatabase _db;

  @override
  Future<void> saveDraftComplete(AssessmentRecord record) async {
    if (!isPersistableBand(record.result.band)) {
      throw ClinicalHistoryImmutable(
        'Refusing to persist band ${record.result.band.wireName}: '
        'NEEDS_MORE_INFO and OUT_OF_SCOPE are routing states, not decisions (§6.3).',
      );
    }
    if (!record.result.hasExplanation) {
      // SI-2 defence in depth: the engine already throws, but nothing without a
      // reason may reach durable storage either.
      throw const ClinicalHistoryImmutable('Refusing to persist a band with no explanation (SI-2).');
    }

    // SI-8: the clinical row and its outbox row commit together or not at all.
    await _db.transaction(() async {
      await _db.into(_db.assessments).insert(_toCompanion(record));
      await _db.into(_db.outbox).insert(
        OutboxCompanion.insert(
          // The assessment id IS the idempotency key the server dedupes on.
          id: record.id,
          entityType: OutboxEntityType.assessment.wireName,
          entityId: record.id,
          payloadJson: jsonEncode({
            'assessment': record.document.toJson(),
            'triage_result': record.result.toJson(),
            'referral_text': record.referralText,
          }),
          nextAttemptAt: _epoch(DateTime.now()),
          state: const Value('PENDING'),
        ),
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  @override
  Future<void> markFinal(String assessmentId) async {
    // The only mutation the append-only trigger permits.
    await (_db.update(_db.assessments)
          ..where((table) => table.id.equals(assessmentId) & table.status.equals('DRAFT_COMPLETE')))
        .write(const AssessmentsCompanion(status: Value('FINAL')));
  }

  @override
  Future<void> supersede({required String supersededId, required AssessmentRecord replacement}) async {
    final original = await findById(supersededId);
    if (original == null) {
      throw ClinicalHistoryImmutable('Cannot supersede unknown assessment $supersededId.');
    }
    if (replacement.document.supersedesId != supersededId) {
      throw ClinicalHistoryImmutable(
        'A superseding assessment must declare supersedes_id = $supersededId (SI-7).',
      );
    }
    // The original row is not touched: the correction is a new insert.
    await saveDraftComplete(replacement);
  }

  @override
  Future<AssessmentRecord?> findById(String id) async {
    final row = await (_db.select(_db.assessments)..where((table) => table.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toRecord(row);
  }

  @override
  Stream<List<AssessmentRecord>> watchRecent({int limit = 50}) =>
      (_db.select(_db.assessments)
            ..orderBy([(table) => OrderingTerm.desc(table.createdAtDevice)])
            ..limit(limit))
          .watch()
          .map((rows) => rows.map(_toRecord).toList(growable: false));

  @override
  Stream<List<AssessmentRecord>> watchForPatient(String patientId) =>
      (_db.select(_db.assessments)
            ..where((table) => table.patientId.equals(patientId))
            ..orderBy([(table) => OrderingTerm.desc(table.createdAtDevice)]))
          .watch()
          .map((rows) => rows.map(_toRecord).toList(growable: false));

  @override
  Future<AssessmentRecord?> latestForPatient(String patientId) async {
    final row = await (_db.select(_db.assessments)
          ..where((table) => table.patientId.equals(patientId))
          ..orderBy([(table) => OrderingTerm.desc(table.createdAtDevice)])
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _toRecord(row);
  }

  @override
  Stream<int> watchPendingCount() {
    final query = _db.selectOnly(_db.outbox)
      ..addColumns([_db.outbox.id.count()])
      ..where(_db.outbox.state.isIn(['PENDING', 'IN_FLIGHT']));
    return query.map((row) => row.read(_db.outbox.id.count()) ?? 0).watchSingle();
  }

  AssessmentsCompanion _toCompanion(AssessmentRecord record) => AssessmentsCompanion.insert(
    id: record.id,
    patientId: record.patientId,
    workerId: record.document.workerId,
    encounterType: Value(record.document.encounterType.wireName),
    followupId: Value(record.document.followupId),
    supersedesId: Value(record.document.supersedesId),
    payloadJson: jsonEncode(record.document.toJson()),
    triageJson: jsonEncode(record.result.toJson()),
    band: record.result.band.wireName,
    referralText: record.referralText,
    createdAtDevice: _epoch(record.createdAt),
    status: record.status.wireName,
    rulesetVersion: record.result.rulesetVersion,
    engineVersion: Value(record.result.engineVersion),
  );

  static AssessmentRecord _toRecord(AssessmentRow row) => AssessmentRecord(
    document: ClinicalAssessmentDocument.fromJson(jsonDecode(row.payloadJson) as JsonMap),
    result: ClinicalTriageResult.fromJson(jsonDecode(row.triageJson) as JsonMap),
    referralText: row.referralText,
    status: AssessmentStatusX.fromWire(row.status),
  );
}

class _OutboxRepository implements OutboxRepository {
  _OutboxRepository(this._db);

  final SetuDatabase _db;

  @override
  Future<List<OutboxEntry>> due(DateTime now) async {
    final rows = await (_db.select(_db.outbox)
          ..where((table) => table.state.equals('PENDING') & table.nextAttemptAt.isSmallerOrEqualValue(_epoch(now)))
          ..orderBy([(table) => OrderingTerm.asc(table.nextAttemptAt)]))
        .get();
    return rows.map(_toEntry).toList(growable: false);
  }

  @override
  Stream<List<OutboxEntry>> watchAll() =>
      _db.select(_db.outbox).watch().map((rows) => rows.map(_toEntry).toList(growable: false));

  @override
  Stream<List<OutboxEntry>> watchNeedsAttention() =>
      (_db.select(_db.outbox)..where((table) => table.state.equals('FAILED_PERMANENT')))
          .watch()
          .map((rows) => rows.map(_toEntry).toList(growable: false));

  @override
  Future<void> markInFlight(String id) => (_db.update(_db.outbox)..where((table) => table.id.equals(id)))
      .write(const OutboxCompanion(state: Value('IN_FLIGHT')));

  @override
  Future<void> markSent(String id) => (_db.update(_db.outbox)..where((table) => table.id.equals(id)))
      .write(const OutboxCompanion(state: Value('SENT'), lastError: Value(null)));

  @override
  Future<void> markFailed({required String id, required String error, required DateTime nextAttemptAt}) async {
    final row = await (_db.select(_db.outbox)..where((table) => table.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    await (_db.update(_db.outbox)..where((table) => table.id.equals(id))).write(
      OutboxCompanion(
        state: const Value('PENDING'),
        attemptCount: Value(row.attemptCount + 1),
        nextAttemptAt: Value(_epoch(nextAttemptAt)),
        lastError: Value(error),
      ),
    );
  }

  @override
  Future<void> markFailedPermanent({required String id, required String error}) =>
      (_db.update(_db.outbox)..where((table) => table.id.equals(id))).write(
        OutboxCompanion(state: const Value('FAILED_PERMANENT'), lastError: Value(error)),
      );

  static OutboxEntry _toEntry(OutboxRow row) => OutboxEntry(
    id: row.id,
    entityType: OutboxEntityTypeX.fromWire(row.entityType),
    entityId: row.entityId,
    payloadJson: row.payloadJson,
    attemptCount: row.attemptCount,
    nextAttemptAt: _time(row.nextAttemptAt),
    state: OutboxStateX.fromWire(row.state),
    lastError: row.lastError,
  );
}

class _FollowupRepository implements FollowupRepository {
  _FollowupRepository(this._db);

  final SetuDatabase _db;

  @override
  Future<void> upsertAll(List<FollowupRecord> followups) async {
    // A follow-up the worker has already completed is never reopened by a
    // later server pull, so completed ids are filtered out before the write.
    final completed = await (_db.select(_db.followups)
          ..where((table) => table.status.equals('COMPLETED')))
        .get();
    final completedIds = completed.map((row) => row.id).toSet();

    await _db.batch((batch) {
      for (final followup in followups) {
        if (completedIds.contains(followup.id)) continue;
        batch.insert(
          _db.followups,
          FollowupsCompanion.insert(
            id: followup.id,
            patientId: followup.patientId,
            sourceAssessmentId: followup.sourceAssessmentId,
            priority: Value(followup.priority),
            instruction: followup.instruction,
            dueBy: _epoch(followup.dueBy),
            status: Value(followup.status.wireName),
            completedByAssessmentId: Value(followup.completedByAssessmentId),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  @override
  Stream<List<FollowupRecord>> watchOpen() =>
      (_db.select(_db.followups)
            ..where((table) => table.status.isNotValue('COMPLETED'))
            ..orderBy([(table) => OrderingTerm.asc(table.dueBy)]))
          .watch()
          .map((rows) => rows.map(_toRecord).toList(growable: false));

  @override
  Future<void> acknowledge(String id) => (_db.update(_db.followups)
        ..where((table) => table.id.equals(id) & table.status.equals('NEW')))
      .write(const FollowupsCompanion(status: Value('ACKNOWLEDGED')));

  @override
  Future<void> completeWith({required String followupId, required String assessmentId}) =>
      _db.transaction(() async {
        await (_db.update(_db.followups)..where((table) => table.id.equals(followupId))).write(
          FollowupsCompanion(
            status: const Value('COMPLETED'),
            completedByAssessmentId: Value(assessmentId),
          ),
        );
        await _db.into(_db.outbox).insert(
          OutboxCompanion.insert(
            id: 'ack-$followupId',
            entityType: OutboxEntityType.followupAck.wireName,
            entityId: followupId,
            payloadJson: jsonEncode({
              'followup_id': followupId,
              'completed_by_assessment_id': assessmentId,
            }),
            nextAttemptAt: _epoch(DateTime.now()),
          ),
          mode: InsertMode.insertOrReplace,
        );
      });

  static FollowupRecord _toRecord(FollowupRow row) => FollowupRecord(
    id: row.id,
    patientId: row.patientId,
    sourceAssessmentId: row.sourceAssessmentId,
    priority: row.priority,
    instruction: row.instruction,
    dueBy: _time(row.dueBy),
    status: FollowupStatusX.fromWire(row.status),
    completedByAssessmentId: row.completedByAssessmentId,
  );
}

class _SyncStateRepository implements SyncStateRepository {
  _SyncStateRepository(this._db);

  final SetuDatabase _db;

  @override
  Future<String?> read(String key) async {
    final row = await (_db.select(_db.syncStateEntries)..where((table) => table.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  @override
  Future<void> write(String key, String value) => _db
      .into(_db.syncStateEntries)
      .insertOnConflictUpdate(SyncStateEntriesCompanion.insert(key: key, value: value));

  @override
  Future<DateTime?> lastSuccessAt() async {
    final raw = await read('last_success_at');
    return raw == null ? null : DateTime.tryParse(raw);
  }

  @override
  Future<String?> pullCursor() => read('pull_cursor');
}
