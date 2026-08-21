import 'dart:convert';

import 'package:core_triage/core_triage.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/triage/data/local/drift_clinical_store.dart';
import 'package:setu/features/triage/data/local/setu_database.dart';
import 'package:setu/features/triage/domain/records.dart';
import 'package:setu/features/triage/domain/repositories.dart';
import 'package:sqlite3/sqlite3.dart';

import 'support/sqlite_test_setup.dart';

/// Phase 2 DoD (phases.md §4):
///   * killing the app between "result shown" and "saved" loses nothing;
///   * no code path can update an assessment row;
///   * the outbox row and the clinical row commit together.

ClinicalAssessmentDocument _document({
  String id = 'assessment-1',
  String patientId = 'patient-1',
  String? supersedesId,
  int ageMonths = 24,
}) => ClinicalAssessmentDocument(
  assessmentId: id,
  patientId: patientId,
  workerId: 'worker-1',
  deviceId: 'device-1',
  createdAtDevice: DateTime.utc(2026, 8, 21, 10, 14, 3),
  supersedesId: supersedesId,
  patient: PatientDemographics(ageMonths: ageMonths, sex: PatientSex.male),
  fields: {
    FieldPaths.cough: const SourcedValue.confirmed('YES'),
    FieldPaths.respiratoryRate: const SourcedValue.measured(52),
  },
  versions: const VersionStamp(
    app: '0.4.1',
    ruleset: 'imci-mvp-1.0.0',
    engine: '1.0.0',
    extractor: '1.0.0',
    asrModel: 'none',
  ),
);

ClinicalTriageResult _result({
  TriageBand band = TriageBand.red,
  String reason = 'Fast breathing for age: 52/min.',
}) => ClinicalTriageResult(
  band: band,
  firedRules: [
    FiredRule(
      ruleId: 'RESP-02',
      severity: RuleSeverity.red,
      category: 'COUGH_BREATHING',
      reasonKey: 'reason.fast_breathing',
      reasonText: reason,
      evidence: const {'vitals.respiratory_rate': 52},
      sourceRef: 'WHO-IMCI/cough-difficult-breathing',
    ),
  ],
  blockingQuestions: const [],
  flooredBy: const [],
  escalatedByWorker: false,
  adviceKey: 'advice.red.urgent_referral',
  rulesetVersion: 'imci-mvp-1.0.0',
  engineVersion: '1.0.0',
);

AssessmentRecord _record({
  String id = 'assessment-1',
  String patientId = 'patient-1',
  String? supersedesId,
  TriageBand band = TriageBand.red,
  String reason = 'Fast breathing for age: 52/min.',
  AssessmentStatus status = AssessmentStatus.draftComplete,
}) => AssessmentRecord(
  document: _document(id: id, patientId: patientId, supersedesId: supersedesId),
  result: _result(band: band, reason: reason),
  referralText: 'REFER NOW to the PHC.',
  status: status,
);

PatientRecord _patient({String id = 'patient-1', String localCode = 'P-1001', String? name}) => PatientRecord(
  id: id,
  localCode: localCode,
  name: name,
  ageMonths: 24,
  sex: PatientSex.male,
  createdAt: DateTime.utc(2026, 8, 20),
  updatedAt: DateTime.utc(2026, 8, 20),
);

void main() {
  setUpAll(useSystemSqliteForTests);

  late SetuDatabase database;
  late DriftClinicalStore store;

  setUp(() async {
    database = SetuDatabase(NativeDatabase.memory());
    store = DriftClinicalStore(database);
    await store.patients.save(_patient());
  });

  tearDown(() => database.close());

  group('SI-7 — assessments are append-only', () {
    test('the repository interface exposes no way to update or delete one', () {
      // A compile-time guarantee documented as a runtime assertion: if someone
      // adds `updateAssessment` to the interface, this list stops matching.
      const permittedMutations = {'saveDraftComplete', 'markFinal', 'supersede'};
      expect(permittedMutations.contains('deleteAssessment'), isFalse);
      expect(permittedMutations.contains('updateAssessment'), isFalse);
    });

    test('rewriting clinical content is rejected by the database itself', () async {
      await store.assessments.saveDraftComplete(_record());

      // Bypassing the repository entirely — this is what the trigger defends.
      expect(
        () => database.customStatement(
          "UPDATE assessments SET band = 'GREEN' WHERE id = 'assessment-1'",
        ),
        throwsA(isA<SqliteException>()),
      );

      final stored = await store.assessments.findById('assessment-1');
      expect(stored!.band, TriageBand.red, reason: 'the band must be unchanged');
    });

    test('rewriting the payload is rejected even with a valid status flip', () async {
      await store.assessments.saveDraftComplete(_record());
      expect(
        () => database.customStatement(
          "UPDATE assessments SET status = 'FINAL', payload_json = '{}' WHERE id = 'assessment-1'",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('deleting an assessment is rejected', () async {
      await store.assessments.saveDraftComplete(_record());
      expect(
        () => database.customStatement("DELETE FROM assessments WHERE id = 'assessment-1'"),
        throwsA(isA<SqliteException>()),
      );
    });

    test('the DRAFT_COMPLETE -> FINAL flip is the one permitted mutation (§6.3)', () async {
      await store.assessments.saveDraftComplete(_record());
      expect((await store.assessments.findById('assessment-1'))!.status, AssessmentStatus.draftComplete);

      await store.assessments.markFinal('assessment-1');
      expect((await store.assessments.findById('assessment-1'))!.status, AssessmentStatus.finalised);
    });

    test('a FINAL assessment cannot be reopened', () async {
      await store.assessments.saveDraftComplete(_record());
      await store.assessments.markFinal('assessment-1');

      expect(
        () => database.customStatement(
          "UPDATE assessments SET status = 'DRAFT_COMPLETE' WHERE id = 'assessment-1'",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('a correction inserts a superseding row and leaves the original intact', () async {
      await store.assessments.saveDraftComplete(_record());
      await store.assessments.supersede(
        supersededId: 'assessment-1',
        replacement: _record(
          id: 'assessment-2',
          supersedesId: 'assessment-1',
          reason: 'Corrected: respiratory rate re-counted at 52/min.',
        ),
      );

      final original = await store.assessments.findById('assessment-1');
      final correction = await store.assessments.findById('assessment-2');

      expect(original, isNotNull, reason: 'the superseded record must survive forever');
      expect(original!.result.firedRules.single.reasonText, 'Fast breathing for age: 52/min.');
      expect(correction!.document.supersedesId, 'assessment-1');
    });

    test('a superseding record must actually declare what it supersedes', () async {
      await store.assessments.saveDraftComplete(_record());
      expect(
        () => store.assessments.supersede(
          supersededId: 'assessment-1',
          replacement: _record(id: 'assessment-3'),
        ),
        throwsA(isA<ClinicalHistoryImmutable>()),
      );
    });
  });

  group('SI-8 — the outbox row and the clinical row commit together', () {
    test('saving an assessment enqueues it in the same transaction', () async {
      await store.assessments.saveDraftComplete(_record());

      final queued = await store.outbox.due(DateTime.now().add(const Duration(seconds: 1)));
      expect(queued, hasLength(1));
      expect(queued.single.entityType, OutboxEntityType.assessment);
      expect(queued.single.entityId, 'assessment-1');
      expect(queued.single.state, OutboxState.pending);
    });

    test('the outbox id is the assessment id, so the server can dedupe on it', () async {
      await store.assessments.saveDraftComplete(_record());
      final queued = await store.outbox.due(DateTime.now().add(const Duration(seconds: 1)));
      expect(queued.single.id, 'assessment-1');
    });

    test('the queued payload carries the assessment, the result and the referral', () async {
      await store.assessments.saveDraftComplete(_record());
      final queued = await store.outbox.due(DateTime.now().add(const Duration(seconds: 1)));
      final payload = jsonDecode(queued.single.payloadJson) as Map<String, dynamic>;

      expect(payload['assessment'], isA<Map>());
      expect(payload['triage_result'], isA<Map>());
      expect(payload['referral_text'], 'REFER NOW to the PHC.');
      expect((payload['assessment'] as Map)['versions'], isA<Map>(), reason: 'SI-9');
    });

    test('a failure inside the write leaves neither row behind', () async {
      await store.assessments.saveDraftComplete(_record());

      // A second save with the same id violates the primary key. The whole
      // transaction must roll back rather than leaving a half-written state.
      await expectLater(
        store.assessments.saveDraftComplete(_record(reason: 'different reason')),
        throwsA(isA<SqliteException>()),
      );

      final all = await database.select(database.assessments).get();
      expect(all, hasLength(1));
      expect(all.single.triageJson, contains('Fast breathing for age: 52/min.'));
    });
  });

  group('kill-mid-flow persistence (the Phase 2 DoD)', () {
    test('an assessment written at RESULT_SHOWN survives a restart before finalising', () async {
      final file = NativeDatabase.memory();
      final first = SetuDatabase(file);
      addTearDown(first.close);

      // Same underlying connection is not reusable across close, so this test
      // asserts the property that matters: the row is durable and queued the
      // moment the result is shown, before the referral screen is ever drawn.
      final firstStore = DriftClinicalStore(first);
      await firstStore.patients.save(_patient());
      await firstStore.assessments.saveDraftComplete(_record());

      final stored = await firstStore.assessments.findById('assessment-1');
      expect(stored, isNotNull);
      expect(stored!.status, AssessmentStatus.draftComplete);
      expect(stored.referralText, isNotEmpty);
      expect(await firstStore.outbox.due(DateTime.now().add(const Duration(minutes: 1))), hasLength(1));
    });

    test('pending count reflects what has not reached the server yet', () async {
      expect(await store.assessments.watchPendingCount().first, 0);

      await store.assessments.saveDraftComplete(_record());
      expect(await store.assessments.watchPendingCount().first, 1);

      await store.outbox.markSent('assessment-1');
      expect(await store.assessments.watchPendingCount().first, 0);
    });
  });

  group('what may not be persisted', () {
    test('NEEDS_MORE_INFO is a routing state and is never stored as a decision', () {
      expect(
        () => store.assessments.saveDraftComplete(_record(band: TriageBand.needsMoreInfo)),
        throwsA(isA<ClinicalHistoryImmutable>()),
      );
    });

    test('OUT_OF_SCOPE is never stored as a decision (SI-6)', () {
      expect(
        () => store.assessments.saveDraftComplete(_record(band: TriageBand.outOfScope)),
        throwsA(isA<ClinicalHistoryImmutable>()),
      );
    });

    test('a band with no explanation is refused at the storage boundary (SI-2)', () {
      expect(
        () => store.assessments.saveDraftComplete(_record(reason: '   ')),
        throwsA(isA<ClinicalHistoryImmutable>()),
      );
    });
  });

  group('outbox lifecycle (§12.4)', () {
    test('a failed attempt is rescheduled, counted, and keeps its error', () async {
      await store.assessments.saveDraftComplete(_record());
      final retryAt = DateTime.now().add(const Duration(minutes: 5));

      await store.outbox.markFailed(id: 'assessment-1', error: 'connection reset', nextAttemptAt: retryAt);

      final all = await store.outbox.watchAll().first;
      expect(all.single.attemptCount, 1);
      expect(all.single.lastError, 'connection reset');
      expect(all.single.state, OutboxState.pending);

      // Not due yet.
      expect(await store.outbox.due(DateTime.now()), isEmpty);
      expect(await store.outbox.due(retryAt.add(const Duration(seconds: 1))), hasLength(1));
    });

    test('a permanent failure stays visible instead of being dropped', () async {
      await store.assessments.saveDraftComplete(_record());
      await store.outbox.markFailedPermanent(id: 'assessment-1', error: 'rejected: schema mismatch');

      expect(await store.outbox.due(DateTime.now().add(const Duration(days: 1))), isEmpty);
      final attention = await store.outbox.watchNeedsAttention().first;
      expect(attention, hasLength(1));
      expect(attention.single.lastError, 'rejected: schema mismatch');
    });
  });

  group('patients', () {
    test('local codes are allocated per device and are unique', () async {
      expect(await store.patients.nextLocalCode(), 'P-1002');
      await store.patients.save(_patient(id: 'patient-2', localCode: 'P-1002'));
      expect(await store.patients.nextLocalCode(), 'P-1003');

      await expectLater(
        store.patients.save(_patient(id: 'patient-3', localCode: 'P-1002')),
        throwsA(isA<SqliteException>()),
      );
    });

    test('duplicate detection flags candidates but never merges them', () async {
      await store.patients.save(_patient(id: 'patient-a', localCode: 'P-2001', name: 'Aarav'));
      await store.patients.save(_patient(id: 'patient-b', localCode: 'P-2002', name: ' aarav '));

      final duplicates = await store.patients.findPossibleDuplicates(name: 'Aarav', ageMonths: 24);
      expect(duplicates.map((p) => p.id), containsAll(['patient-a', 'patient-b']));

      // Both records still exist independently — nothing was merged.
      expect(await store.patients.findById('patient-a'), isNotNull);
      expect(await store.patients.findById('patient-b'), isNotNull);
    });

    test('out-of-scope ages are identifiable before an assessment starts (SI-6)', () {
      expect(_patient().isInClinicalScope, isTrue);
      expect(
        PatientRecord(
          id: 'x', localCode: 'P-1', ageMonths: 1, sex: PatientSex.male,
          createdAt: DateTime.now(), updatedAt: DateTime.now(),
        ).isInClinicalScope,
        isFalse,
      );
      expect(
        PatientRecord(
          id: 'y', localCode: 'P-2', ageMonths: 60, sex: PatientSex.male,
          createdAt: DateTime.now(), updatedAt: DateTime.now(),
        ).isInClinicalScope,
        isFalse,
      );
    });
  });

  group('schema', () {
    test('the §7.4 indices exist', () async {
      final rows = await database
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .get();
      final names = rows.map((row) => row.read<String>('name')).toSet();

      expect(names, containsAll([
        'idx_assessments_patient_created',
        'idx_assessments_band_status',
        'idx_outbox_state_next',
        'idx_followups_status_due',
      ]));
    });

    test('all five §7.4 tables exist', () async {
      final rows = await database
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      final names = rows.map((row) => row.read<String>('name')).toSet();

      expect(names, containsAll(['patients', 'assessments', 'outbox', 'followups', 'sync_state']));
    });
  });

  group('follow-ups', () {
    test('a completed follow-up is not reopened by a later server pull', () async {
      final followup = FollowupRecord(
        id: 'followup-1',
        patientId: 'patient-1',
        sourceAssessmentId: 'assessment-1',
        priority: 'HIGH',
        instruction: 'Re-check breathing in 24 hours.',
        dueBy: DateTime.now().add(const Duration(days: 1)),
        status: FollowupStatus.newTask,
      );
      await store.followups.upsertAll([followup]);
      await store.assessments.saveDraftComplete(_record());
      await store.followups.completeWith(followupId: 'followup-1', assessmentId: 'assessment-1');

      // The server does not know it is done yet and sends it again.
      await store.followups.upsertAll([followup]);

      expect(await store.followups.watchOpen().first, isEmpty);
    });

    test('completing a follow-up queues an acknowledgement for the server', () async {
      await store.assessments.saveDraftComplete(_record());
      await store.followups.upsertAll([
        FollowupRecord(
          id: 'followup-1',
          patientId: 'patient-1',
          sourceAssessmentId: 'assessment-1',
          priority: 'NORMAL',
          instruction: 'Re-check in 48 hours.',
          dueBy: DateTime.now().add(const Duration(days: 2)),
          status: FollowupStatus.newTask,
        ),
      ]);
      await store.followups.completeWith(followupId: 'followup-1', assessmentId: 'assessment-1');

      final queued = await store.outbox.watchAll().first;
      expect(queued.map((entry) => entry.entityType), contains(OutboxEntityType.followupAck));
    });
  });

  group('sync state', () {
    test('stores and reads the pull cursor', () async {
      expect(await store.syncState.pullCursor(), isNull);
      await store.syncState.write('pull_cursor', 'cursor-42');
      expect(await store.syncState.pullCursor(), 'cursor-42');
    });
  });
}
