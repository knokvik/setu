import 'dart:convert';
import 'dart:math';

import 'package:core_triage/core_triage.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/triage/data/local/drift_clinical_store.dart';
import 'package:setu/features/triage/data/local/setu_database.dart';
import 'package:setu/features/triage/data/sync/followup_puller.dart';
import 'package:setu/features/triage/data/sync/outbox_drain.dart';
import 'package:setu/features/triage/data/sync/sync_backoff.dart';
import 'package:setu/features/triage/data/sync/sync_client.dart';
import 'package:setu/features/triage/domain/records.dart';

import 'support/sqlite_test_setup.dart';

/// A scripted server for the pull path.
class _PullClient implements SyncClient {
  _PullClient(this.outcomes);

  final List<SyncPullOutcome> outcomes;
  final List<String?> cursors = [];
  int _index = 0;

  @override
  Future<SyncBatchOutcome> pushBatch({
    required String deviceId,
    required List<JsonMap> items,
  }) async => const SyncBatchAccepted([]);

  @override
  Future<SyncPullOutcome> pull({String? cursor}) async {
    cursors.add(cursor);
    final outcome = outcomes[_index.clamp(0, outcomes.length - 1)];
    _index++;
    return outcome;
  }
}

/// A scripted server, so drain behaviour can be tested without a network.
class _FakeSyncClient implements SyncClient {
  _FakeSyncClient(this.responses);

  final List<SyncBatchOutcome> responses;
  final List<List<JsonMap>> sentBatches = [];
  int _index = 0;

  @override
  Future<SyncBatchOutcome> pushBatch({
    required String deviceId,
    required List<JsonMap> items,
  }) async {
    sentBatches.add(items);
    final response = responses[_index.clamp(0, responses.length - 1)];
    _index++;
    return response;
  }

  @override
  Future<SyncPullOutcome> pull({String? cursor}) async =>
      const SyncPullSucceeded(SyncPullPage());
}

ClinicalAssessmentDocument _document(String id) => ClinicalAssessmentDocument(
  assessmentId: id,
  patientId: 'patient-1',
  workerId: 'worker-1',
  deviceId: 'device-1',
  createdAtDevice: DateTime.utc(2026, 8, 21, 10, 14),
  patient: const PatientDemographics(ageMonths: 24, sex: PatientSex.male),
  fields: {FieldPaths.cough: const SourcedValue.guided('YES')},
  versions: const VersionStamp(
    app: '0.4.1', ruleset: 'imci-mvp-1.0.0', engine: '1.0.0', extractor: 'none', asrModel: 'none',
  ),
);

AssessmentRecord _record(String id) => AssessmentRecord(
  document: _document(id),
  result: ClinicalTriageResult(
    band: TriageBand.red,
    firedRules: const [
      FiredRule(
        ruleId: 'RESP-02', severity: RuleSeverity.red, category: 'COUGH_BREATHING',
        reasonKey: 'reason.fast_breathing', reasonText: 'Fast breathing.', evidence: {},
      ),
    ],
    blockingQuestions: const [],
    flooredBy: const [],
    escalatedByWorker: false,
    adviceKey: 'advice.red.urgent_referral',
    rulesetVersion: 'imci-mvp-1.0.0',
    engineVersion: '1.0.0',
  ),
  referralText: 'REFER NOW',
  status: AssessmentStatus.draftComplete,
);

void main() {
  setUpAll(useSystemSqliteForTests);

  group('§12.4 backoff schedule', () {
    test('follows 30 s → 2 m → 10 m → 1 h → 6 h → 24 h', () {
      // Zero jitter isolates the schedule itself.
      const backoff = SyncBackoff(jitterFraction: 0);
      expect(backoff.delayFor(0), const Duration(seconds: 30));
      expect(backoff.delayFor(1), const Duration(minutes: 2));
      expect(backoff.delayFor(2), const Duration(minutes: 10));
      expect(backoff.delayFor(3), const Duration(hours: 1));
      expect(backoff.delayFor(4), const Duration(hours: 6));
      expect(backoff.delayFor(5), const Duration(hours: 24));
    });

    test('caps at 24 hours rather than growing without bound', () {
      const backoff = SyncBackoff(jitterFraction: 0);
      expect(backoff.delayFor(9), const Duration(hours: 24));
      expect(backoff.delayFor(100), const Duration(hours: 24));
    });

    test('applies at most ±20% jitter', () {
      final backoff = SyncBackoff(random: Random(42));
      for (var attempt = 0; attempt < SyncBackoff.schedule.length; attempt++) {
        final base = SyncBackoff.schedule[attempt].inMilliseconds;
        for (var draw = 0; draw < 50; draw++) {
          final delay = backoff.delayFor(attempt).inMilliseconds;
          expect(delay, greaterThanOrEqualTo((base * 0.8).floor() - 1));
          expect(delay, lessThanOrEqualTo((base * 1.2).ceil() + 1));
        }
      }
    });

    test('jitter actually spreads devices apart', () {
      // Forty devices regaining signal at once must not retry in lockstep.
      final delays = {
        for (var device = 0; device < 40; device++)
          SyncBackoff(random: Random(device)).delayFor(0).inMilliseconds,
      };
      expect(delays.length, greaterThan(20), reason: 'delays must not cluster on one value');
    });
  });

  group('§12.2 outbox drain', () {
    late SetuDatabase database;
    late DriftClinicalStore store;

    setUp(() async {
      database = SetuDatabase(NativeDatabase.memory());
      store = DriftClinicalStore(database);
      await store.patients.save(PatientRecord(
        id: 'patient-1',
        localCode: 'P-1001',
        ageMonths: 24,
        sex: PatientSex.male,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
    });

    tearDown(() => database.close());

    OutboxDrain drainWith(_FakeSyncClient client) => OutboxDrain(
      store: store,
      client: client,
      deviceId: 'device-1',
      backoff: const SyncBackoff(jitterFraction: 0),
    );

    test('an accepted item is marked sent and stops being due', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([
        const SyncBatchAccepted([SyncItemResult(id: 'a-1', status: 'ACCEPTED', serverId: 's-1')]),
      ]);

      final report = await drainWith(client).drain();

      expect(report.sent, 1);
      expect(await store.outbox.due(DateTime.now().add(const Duration(days: 2))), isEmpty);
    });

    test('a duplicate counts as sent — that is what idempotency is for', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([
        const SyncBatchAccepted([
          SyncItemResult(id: 'a-1', status: 'ACCEPTED', serverId: 's-1', duplicate: true),
        ]),
      ]);

      expect((await drainWith(client).drain()).sent, 1);
    });

    test('an unreachable server reschedules instead of dropping', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([const SyncBatchUnreachable('no network')]);

      final report = await drainWith(client).drain();

      expect(report.unreachable, isTrue);
      expect(report.retryScheduled, 1);
      final entry = (await store.outbox.watchAll().first).single;
      expect(entry.state, OutboxState.pending);
      expect(entry.attemptCount, 1);
      expect(entry.lastError, contains('no network'));
    });

    test('a rescheduled row is not due again until its backoff elapses', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      await drainWith(_FakeSyncClient([const SyncBatchUnreachable('no network')])).drain();

      expect(await store.outbox.due(DateTime.now()), isEmpty);
      expect(
        await store.outbox.due(DateTime.now().add(const Duration(seconds: 31))),
        hasLength(1),
      );
    });

    test('a non-retryable rejection surfaces on Needs attention, never silently dropped', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([
        const SyncBatchAccepted([
          SyncItemResult(
            id: 'a-1',
            status: 'REJECTED',
            errorCode: 'SCHEMA_VERSION_UNSUPPORTED',
            errorDetail: 'server supports 1.0.0',
            retryable: false,
          ),
        ]),
      ]);

      final report = await drainWith(client).drain();

      expect(report.failedPermanent, 1);
      final attention = await store.outbox.watchNeedsAttention().first;
      expect(attention, hasLength(1));
      expect(attention.single.lastError, contains('SCHEMA_VERSION_UNSUPPORTED'));
    });

    test('a retryable rejection is rescheduled rather than abandoned', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([
        const SyncBatchAccepted([
          SyncItemResult(id: 'a-1', status: 'REJECTED', errorCode: 'TEMP', retryable: true),
        ]),
      ]);

      expect((await drainWith(client).drain()).retryScheduled, 1);
      expect((await store.outbox.watchNeedsAttention().first), isEmpty);
    });

    test('an item the server said nothing about is retried, not assumed sent', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([const SyncBatchAccepted([])]);

      final report = await drainWith(client).drain();

      expect(report.sent, 0);
      expect(report.retryScheduled, 1);
    });

    test('a whole-batch rejection fails the batch permanently', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([
        const SyncBatchRejected(code: 'DEVICE_REVOKED', detail: 'revoked'),
      ]);

      expect((await drainWith(client).drain()).failedPermanent, 1);
      expect(await store.outbox.watchNeedsAttention().first, hasLength(1));
    });

    test('not being signed in makes the queue wait, not fail', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([const SyncBatchUnauthenticated()]);

      final report = await drainWith(client).drain();

      expect(report.retryScheduled, 1);
      expect(report.failedPermanent, 0, reason: 'no credentials is not a bad record');
      final entry = (await store.outbox.watchAll().first).single;
      expect(entry.state, OutboxState.pending);
      expect(entry.lastError, contains('sign-in'));
    });

    test('the batch is capped at 25 items', () async {
      for (var index = 0; index < 30; index++) {
        await store.assessments.saveDraftComplete(_record('a-$index'));
      }
      final client = _FakeSyncClient([const SyncBatchAccepted([])]);
      await drainWith(client).drain();

      expect(client.sentBatches.single, hasLength(25));
    });

    test('the wire item carries the §7.1 payload and the triage result', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      final client = _FakeSyncClient([const SyncBatchAccepted([])]);
      await drainWith(client).drain();

      final item = client.sentBatches.single.single;
      expect(item['type'], 'ASSESSMENT');
      expect(item['id'], 'a-1');
      expect((item['payload'] as Map)['schema_version'], '1.0.0');
      expect((item['triage_result'] as Map)['band'], 'RED');
      expect(item['referral_text'], 'REFER NOW');
    });

    test('a follow-up acknowledgement is sent in its own item shape', () async {
      await store.assessments.saveDraftComplete(_record('a-1'));
      await store.followups.upsertAll([
        FollowupRecord(
          id: 'f-1',
          patientId: 'patient-1',
          sourceAssessmentId: 'a-1',
          priority: 'HIGH',
          instruction: 'Re-check breathing',
          dueBy: DateTime.now().add(const Duration(days: 1)),
          status: FollowupStatus.newTask,
        ),
      ]);
      await store.followups.completeWith(followupId: 'f-1', assessmentId: 'a-1');

      final client = _FakeSyncClient([const SyncBatchAccepted([])]);
      await drainWith(client).drain();

      final ack = client.sentBatches.single.firstWhere((item) => item['type'] == 'FOLLOWUP_ACK');
      expect(ack['followup_id'], 'f-1');
      expect(ack['completed_by_assessment_id'], 'a-1');
    });

    test('nothing due means no request is made at all', () async {
      final client = _FakeSyncClient([const SyncBatchAccepted([])]);
      final report = await drainWith(client).drain();

      expect(report.didAnything, isFalse);
      expect(client.sentBatches, isEmpty);
    });
  });

  group('§12.4 pull to device', () {
    late SetuDatabase database;
    late DriftClinicalStore store;

    setUp(() async {
      database = SetuDatabase(NativeDatabase.memory());
      store = DriftClinicalStore(database);
      await store.patients.save(PatientRecord(
        id: 'patient-1',
        localCode: 'P-1001',
        ageMonths: 24,
        sex: PatientSex.male,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
    });

    tearDown(() => database.close());

    JsonMap wireFollowup({String id = 'f-1', String status = 'NEW'}) => {
      'id': id,
      'patient_id': 'patient-1',
      'source_assessment_id': 'a-1',
      'priority': 'HIGH',
      'instruction': 'Re-count respiratory rate',
      'due_by': DateTime.now().add(const Duration(days: 1)).toUtc().toIso8601String(),
      'status': status,
    };

    test('a pulled follow-up lands on the device and is open', () async {
      final client = _PullClient([
        SyncPullSucceeded(SyncPullPage(followups: [wireFollowup()], nextCursor: 'cursor-1')),
      ]);

      final count = await FollowupPuller(store: store, client: client).pull();

      expect(count, 1);
      final open = await store.followups.watchOpen().first;
      expect(open.single.instruction, 'Re-count respiratory rate');
      expect(open.single.isHighPriority, isTrue);
    });

    test('the cursor advances and is sent on the next pull', () async {
      final client = _PullClient([
        SyncPullSucceeded(SyncPullPage(followups: [wireFollowup()], nextCursor: 'cursor-1')),
        const SyncPullSucceeded(SyncPullPage(nextCursor: 'cursor-1')),
      ]);
      final puller = FollowupPuller(store: store, client: client);

      await puller.pull();
      await puller.pull();

      expect(client.cursors, [null, 'cursor-1']);
      expect(await store.syncState.pullCursor(), 'cursor-1');
    });

    test('a failed pull leaves the cursor untouched so the window is retried', () async {
      final client = _PullClient([
        SyncPullSucceeded(SyncPullPage(followups: [wireFollowup()], nextCursor: 'cursor-1')),
        const SyncPullFailed('no network'),
      ]);
      final puller = FollowupPuller(store: store, client: client);

      await puller.pull();
      expect(await puller.pull(), 0);

      expect(await store.syncState.pullCursor(), 'cursor-1',
          reason: 'a failure must not advance past unseen rows');
    });

    test('a follow-up completed locally is not reopened by a later pull', () async {
      final client = _PullClient([
        SyncPullSucceeded(SyncPullPage(followups: [wireFollowup()], nextCursor: 'c1')),
        SyncPullSucceeded(SyncPullPage(followups: [wireFollowup()], nextCursor: 'c2')),
      ]);
      final puller = FollowupPuller(store: store, client: client);

      await puller.pull();
      await store.assessments.saveDraftComplete(_record('a-1'));
      await store.followups.completeWith(followupId: 'f-1', assessmentId: 'a-1');

      await puller.pull();

      expect(await store.followups.watchOpen().first, isEmpty);
    });

    test('a malformed row is skipped rather than crashing the pull', () async {
      final client = _PullClient([
        SyncPullSucceeded(SyncPullPage(
          followups: [
            {'id': 'broken'}, // no patient_id, no due_by
            wireFollowup(id: 'f-good'),
          ],
          nextCursor: 'c1',
        )),
      ]);

      expect(await FollowupPuller(store: store, client: client).pull(), 1);
      expect((await store.followups.watchOpen().first).single.id, 'f-good');
    });

    test('an empty page is not an error and does not disturb the cursor', () async {
      final client = _PullClient([const SyncPullSucceeded(SyncPullPage())]);
      expect(await FollowupPuller(store: store, client: client).pull(), 0);
      expect(await store.syncState.pullCursor(), isNull);
    });
  });

  group('SyncItemResult parsing', () {
    test('reads the RFC-7807 style item error', () {
      final result = SyncItemResult.fromJson(jsonDecode(jsonEncode({
        'id': 'a-1',
        'status': 'REJECTED',
        'error': {'code': 'TOO_MANY_ITEMS', 'detail': 'max 25', 'retryable': false},
      })) as Map<String, dynamic>);

      expect(result.accepted, isFalse);
      expect(result.errorCode, 'TOO_MANY_ITEMS');
      expect(result.retryable, isFalse);
    });
  });
}
