import 'dart:async';

import 'package:core_triage/core_triage.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/sync/application/sync_controller.dart';
import 'package:setu/features/triage/data/local/drift_clinical_store.dart';
import 'package:setu/features/triage/data/local/setu_database.dart';
import 'package:setu/features/triage/data/sync/outbox_drain.dart';
import 'package:setu/features/triage/data/sync/sync_backoff.dart';
import 'package:setu/features/triage/data/sync/sync_client.dart';
import 'package:setu/features/triage/domain/records.dart';

import 'support/sqlite_test_setup.dart';

class _StubClient implements SyncClient {
  _StubClient(this.outcome);
  SyncBatchOutcome outcome;
  int calls = 0;

  @override
  Future<SyncBatchOutcome> pushBatch({
    required String deviceId,
    required List<JsonMap> items,
  }) async {
    calls++;
    return switch (outcome) {
      SyncBatchAccepted() => SyncBatchAccepted([
        for (final item in items)
          SyncItemResult(id: item['id'] as String, status: 'ACCEPTED', serverId: 's'),
      ]),
      _ => outcome,
    };
  }

  SyncPullOutcome pullOutcome = const SyncPullSucceeded(SyncPullPage());
  int pullCalls = 0;
  String? lastCursor;

  @override
  Future<SyncPullOutcome> pull({String? cursor}) async {
    pullCalls++;
    lastCursor = cursor;
    return pullOutcome;
  }
}

AssessmentRecord _record(String id) => AssessmentRecord(
  document: ClinicalAssessmentDocument(
    assessmentId: id,
    patientId: 'patient-1',
    workerId: 'worker-1',
    deviceId: 'device-1',
    createdAtDevice: DateTime.utc(2026, 8, 21),
    patient: const PatientDemographics(ageMonths: 24, sex: PatientSex.male),
    fields: const {},
    versions: const VersionStamp(
      app: '1', ruleset: 'imci-mvp-1.0.0', engine: '1', extractor: 'none', asrModel: 'none',
    ),
  ),
  result: const ClinicalTriageResult(
    band: TriageBand.green,
    firedRules: [
      FiredRule(
        ruleId: 'GREEN-001', severity: RuleSeverity.green, category: 'BASELINE',
        reasonKey: 'k', reasonText: 'No flagged finding.', evidence: {},
      ),
    ],
    blockingQuestions: [],
    flooredBy: [],
    escalatedByWorker: false,
    adviceKey: 'advice.green.routine_followup',
    rulesetVersion: 'imci-mvp-1.0.0',
    engineVersion: '1',
  ),
  referralText: 'Routine',
  status: AssessmentStatus.draftComplete,
);

void main() {
  setUpAll(useSystemSqliteForTests);

  late SetuDatabase database;
  late DriftClinicalStore store;
  late _StubClient client;

  setUp(() async {
    database = SetuDatabase(NativeDatabase.memory());
    store = DriftClinicalStore(database);
    client = _StubClient(const SyncBatchAccepted([]));
    await store.patients.save(PatientRecord(
      id: 'patient-1',
      localCode: 'P-1',
      ageMonths: 24,
      sex: PatientSex.male,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ));
  });

  tearDown(() => database.close());

  SyncController controllerWith({Stream<bool>? connectivity}) => SyncController(
    store: store,
    connectivity: connectivity,
    heartbeat: const Duration(hours: 1),
    drainFactory: () => OutboxDrain(
      store: store,
      client: client,
      deviceId: 'device-1',
      backoff: const SyncBackoff(jitterFraction: 0),
    ),
  );

  test('regaining connectivity triggers a drain without the user asking', () async {
    await store.assessments.saveDraftComplete(_record('a-1'));
    final connectivity = StreamController<bool>();
    final controller = controllerWith(connectivity: connectivity.stream);
    addTearDown(controller.dispose);

    connectivity.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(client.calls, 1);
    expect(await store.assessments.watchPendingCount().first, 0);
    await connectivity.close();
  });

  test('losing connectivity does not trigger anything', () async {
    await store.assessments.saveDraftComplete(_record('a-1'));
    final connectivity = StreamController<bool>();
    final controller = controllerWith(connectivity: connectivity.stream);
    addTearDown(controller.dispose);

    connectivity.add(false);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(client.calls, 0);
    await connectivity.close();
  });

  test('an empty outbox makes no request at all', () async {
    final controller = controllerWith();
    addTearDown(controller.dispose);

    final report = await controller.sync();

    expect(client.calls, 0);
    expect(report.didAnything, isFalse);
    expect(controller.status, isA<SyncIdle>());
    expect((controller.status as SyncIdle).allSynced, isTrue);
  });

  test('overlapping syncs collapse into one in-flight pass', () async {
    await store.assessments.saveDraftComplete(_record('a-1'));
    final controller = controllerWith();
    addTearDown(controller.dispose);

    await Future.wait([controller.sync(), controller.sync(), controller.sync()]);

    expect(client.calls, 1);
  });

  test('the status reports pending count while offline', () async {
    await store.assessments.saveDraftComplete(_record('a-1'));
    client.outcome = const SyncBatchUnreachable('no network');
    final controller = controllerWith();
    addTearDown(controller.dispose);

    await controller.sync();
    final status = controller.status as SyncIdle;

    expect(status.pending, 1, reason: 'offline is a count, never an error state');
    expect(status.allSynced, isFalse);
  });

  test('Retry now clears the backoff so a worker with signal need not wait', () async {
    await store.assessments.saveDraftComplete(_record('a-1'));
    client.outcome = const SyncBatchUnreachable('no network');
    final controller = controllerWith();
    addTearDown(controller.dispose);

    await controller.sync();
    // Backed off: not due again for 30 seconds.
    expect(await store.outbox.due(DateTime.now()), isEmpty);

    client.outcome = const SyncBatchAccepted([]);
    await controller.retryNow();

    expect(await store.assessments.watchPendingCount().first, 0);
  });

  test('permanently failed rows are counted separately from pending', () async {
    await store.assessments.saveDraftComplete(_record('a-1'));
    await store.outbox.markFailedPermanent(id: 'a-1', error: 'schema mismatch');

    final controller = controllerWith();
    addTearDown(controller.dispose);
    await controller.sync();

    final status = controller.status as SyncIdle;
    expect(status.needsAttention, 1);
    expect(status.allSynced, isFalse, reason: 'nothing is silently dropped');
  });

  test('status transitions are observable for the chip', () async {
    await store.assessments.saveDraftComplete(_record('a-1'));
    final controller = controllerWith();
    addTearDown(controller.dispose);

    final seen = <SyncStatus>[];
    final subscription = controller.statusStream.listen(seen.add);

    await controller.sync();
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(seen.whereType<SyncRunning>(), isNotEmpty);
    expect(seen.last, isA<SyncIdle>());
  });
}
