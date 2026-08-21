import 'dart:convert';
import 'dart:io';

import 'package:core_triage/core_triage.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/triage/application/assessment_controller.dart';
import 'package:setu/features/triage/data/local/drift_clinical_store.dart';
import 'package:setu/features/triage/data/local/setu_database.dart';
import 'package:setu/features/triage/domain/assessment_flow.dart';
import 'package:setu/features/triage/domain/records.dart';

import 'support/sqlite_test_setup.dart';

/// Phase 3 Definition of Done (phases.md §4):
///
///   "A complete RED case can be produced end-to-end in airplane mode with no
///    ASR at all, and saved."
///
/// This exercises the real ruleset, the real engine, the real referral builder
/// and the real database. Nothing here is mocked except the clock and the ids,
/// and nothing here touches the network.

Future<RuleSet> _loadRuleSet() async {
  final file = File('${Directory.current.path}/rules/imci-mvp-1.0.0.json');
  return RuleSet.fromJson((jsonDecode(await file.readAsString()) as Map).cast<String, dynamic>());
}

PatientRecord _patient({int ageMonths = 24}) => PatientRecord(
  id: 'p-1',
  localCode: 'P-1023',
  name: 'Aarav',
  ageMonths: ageMonths,
  sex: PatientSex.male,
  village: 'Kondhwa Khurd',
  createdAt: DateTime(2026, 8, 20),
  updatedAt: DateTime(2026, 8, 20),
);

void main() {
  setUpAll(useSystemSqliteForTests);

  late RuleSet ruleset;
  late SetuDatabase database;
  late DriftClinicalStore store;
  late AssessmentController controller;

  setUp(() async {
    ruleset = await _loadRuleSet();
    database = SetuDatabase(NativeDatabase.memory());
    store = DriftClinicalStore(database);
    await store.patients.save(_patient());

    controller = AssessmentController(
      store: store,
      ruleset: ruleset,
      identity: const WorkerIdentity(
        workerId: 'w-1',
        workerName: 'Sunita D.',
        workerCode: 'W-114',
        deviceId: 'device-1',
        contact: '9xxxxx1234',
      ),
      appVersion: '0.4.1',
      locale: 'en',
      clock: () => DateTime(2026, 8, 21, 10, 14),
    );
  });

  tearDown(() => database.close());

  /// A clinically unremarkable answer for each field a RED rule requires.
  /// Tests override only the fields their scenario is actually about.
  SourcedValue _wellChildDefault(String path) => switch (path) {
    FieldPaths.drinkingPattern => const SourcedValue.confirmed('NORMAL'),
    FieldPaths.skinPinch => const SourcedValue.confirmed('NORMAL'),
    FieldPaths.respiratoryRate => const SourcedValue.measured(30),
    FieldPaths.temperatureC => const SourcedValue.measured(36.8),
    FieldPaths.muacMm => const SourcedValue.measured(140),
    _ => const SourcedValue.guided('NO'),
  };

  /// Walks the manual path and answers every field the ruleset's RED rules
  /// require, so the engine has enough to decide (SI-3).
  Future<void> completeAssessment({Map<String, SourcedValue> overrides = const {}}) async {
    controller.dispatch(const BeginAssessment());
    controller.dispatch(const ChooseManual());
    controller.dispatch(const QuestionsComplete());

    for (final path in ruleset.redRequiredFields) {
      controller.dispatch(
        AnswerQuestion(path: path, value: overrides[path] ?? _wellChildDefault(path)),
      );
    }
    for (final entry in overrides.entries) {
      if (ruleset.redRequiredFields.contains(entry.key)) continue;
      controller.dispatch(AnswerQuestion(path: entry.key, value: entry.value));
    }
    controller.dispatch(const QuestionsComplete());
  }

  group('the Phase 3 floor — a RED case, offline, no ASR', () {
    test('produces a RED band with a reason, a referral, and a durable record', () async {
      await controller.selectPatient(_patient());
      // Cough with a respiratory rate above the 12–59 month threshold, and no
      // MUAC tape in the kit.
      await completeAssessment(overrides: {
        FieldPaths.cough: const SourcedValue.guided('YES'),
        FieldPaths.respiratoryRate: const SourcedValue.measured(58),
        FieldPaths.muacMm: const SourcedValue.notAvailable(),
      });

      final afterEvaluation = await controller.evaluate();

      expect(afterEvaluation, isA<ResultShown>());
      final result = (afterEvaluation as ResultShown).result;
      expect(result.band, TriageBand.red);
      expect(result.firedRules.map((rule) => rule.ruleId), contains('RESP-02'));
      expect(result.hasExplanation, isTrue);
      expect(result.firedRules.first.reasonText, contains('58'),
          reason: 'the worker must see the number that triggered the band');

      // §6.3 — durable BEFORE the referral screen is drawn.
      final queued = await store.outbox.due(DateTime.now().add(const Duration(minutes: 1)));
      expect(queued, hasLength(1), reason: 'the record is queued at RESULT_SHOWN, not at the end');
      final saved = await store.assessments.findById(queued.single.entityId);
      expect(saved!.status, AssessmentStatus.draftComplete);
      expect(saved.band, TriageBand.red);

      await controller.generateReferral();
      expect(controller.state, isA<ReferralGenerated>());
      expect(controller.referral!.actionHeaderLineCount, lessThanOrEqualTo(8));
      expect(controller.referral!.plainText, contains('RESP-02'));

      final done = await controller.confirmSaved();
      expect(done, isA<PersistedQueued>());
      expect((await store.assessments.findById(saved.id))!.status, AssessmentStatus.finalised);
    });

    test('the referral names the danger signs that were screened and absent', () async {
      await controller.selectPatient(_patient());
      await completeAssessment(overrides: {
        FieldPaths.cough: const SourcedValue.guided('YES'),
        FieldPaths.respiratoryRate: const SourcedValue.measured(58),
      });
      await controller.evaluate();
      await controller.generateReferral();

      expect(controller.referral!.actionHeader, contains('none of 7 present'));
    });

    test('the stored record carries the ruleset and engine that decided it (SI-9)', () async {
      await controller.selectPatient(_patient());
      await completeAssessment(overrides: {
        FieldPaths.cough: const SourcedValue.guided('YES'),
        FieldPaths.respiratoryRate: const SourcedValue.measured(58),
      });
      await controller.evaluate();

      final saved = (await store.assessments.watchRecent().first).single;
      expect(saved.result.rulesetVersion, 'imci-mvp-1.0.0');
      expect(saved.result.engineVersion, TriageEngine.version);
      expect(saved.document.versions.app, '0.4.1');
      expect(saved.document.versions.asrModel, 'none', reason: 'no ASR was involved');
    });
  });

  group('the system does not cry wolf', () {
    test('a well child with a mild cough gets GREEN, with a reason', () async {
      await controller.selectPatient(_patient());
      await completeAssessment(overrides: {
        FieldPaths.cough: const SourcedValue.guided('YES'),
        FieldPaths.coughDurationDays: const SourcedValue.confirmed(2),
        FieldPaths.respiratoryRate: const SourcedValue.measured(30),
      });

      final state = await controller.evaluate();

      expect(state, isA<ResultShown>());
      expect((state as ResultShown).result.band, TriageBand.green);
      expect(state.result.hasExplanation, isTrue);
    });
  });

  group('SI-3 — missing data blocks the band instead of defaulting to GREEN', () {
    test('an unanswered danger sign yields NEEDS_MORE_INFO naming the question', () async {
      await controller.selectPatient(_patient());
      controller.dispatch(const BeginAssessment());
      controller.dispatch(const ChooseManual());
      controller.dispatch(const QuestionsComplete());

      // Answer everything except one danger sign.
      for (final path in ruleset.redRequiredFields) {
        if (path == FieldPaths.stridorWhenCalm) continue;
        controller.dispatch(AnswerQuestion(path: path, value: _wellChildDefault(path)));
      }
      controller.dispatch(const QuestionsComplete());

      final state = await controller.evaluate();

      expect(state, isA<NeedsMoreInfo>());
      expect((state as NeedsMoreInfo).blockingQuestions, contains(FieldPaths.stridorWhenCalm));

      // Nothing was written: NEEDS_MORE_INFO is not a decision.
      expect(await store.assessments.watchRecent().first, isEmpty);
    });
  });

  group('§10.7 — the unobtainable floor', () {
    test('no thermometer floors an otherwise-green child at YELLOW and says why', () async {
      // A 3-month-old: FEV-02 (temp >= 38.5 in 2-3 months) is applicable, so an
      // unmeasured temperature genuinely cannot be excluded.
      await store.patients.save(_patient(ageMonths: 3));
      await controller.selectPatient(_patient(ageMonths: 3));
      await completeAssessment(overrides: {
        FieldPaths.fever: const SourcedValue.guided('YES'),
        FieldPaths.feverDurationDays: const SourcedValue.confirmed(1),
        FieldPaths.feelsHotToTouch: const SourcedValue.guided('NO'),
        FieldPaths.temperatureC: const SourcedValue.notAvailable(),
      });

      final state = await controller.evaluate();
      final result = (state as ResultShown).result;

      expect(result.band, TriageBand.yellow);
      expect(result.flooredBy, contains(FieldPaths.temperatureC));

      await controller.generateReferral();
      expect(controller.referral!.plainText, contains('could not be excluded'));
      expect(controller.referral!.actionHeader, contains('NOT CHECKED'));
    });
  });

  group('SI-4 — worker escalation', () {
    test('escalating a GREEN case produces RED and supersedes rather than rewrites', () async {
      await controller.selectPatient(_patient());
      await completeAssessment();

      final green = await controller.evaluate();
      expect((green as ResultShown).result.band, TriageBand.green);
      final firstId = (await store.assessments.watchRecent().first).single.id;

      final escalated = await controller.escalateToRed(note: 'she is not herself today');

      expect((escalated as ResultShown).result.band, TriageBand.red);
      expect(escalated.result.escalatedByWorker, isTrue);
      expect(escalated.result.firedRules.map((rule) => rule.ruleId), contains('CMP-02'));

      // SI-7: the original GREEN record still exists, untouched.
      final all = await store.assessments.watchRecent().first;
      expect(all, hasLength(2));
      final original = await store.assessments.findById(firstId);
      expect(original!.band, TriageBand.green);
      expect(all.firstWhere((record) => record.id != firstId).document.supersedesId, firstId);
    });

    test('the escalation reason is shown to the doctor', () async {
      await controller.selectPatient(_patient());
      await completeAssessment();
      await controller.evaluate();
      await controller.escalateToRed(note: 'she is not herself today');
      await controller.generateReferral();

      expect(controller.referral!.actionHeader, contains('ESCALATED BY WORKER'));
      expect(controller.referral!.plainText, contains('not by a rule threshold'));
    });
  });

  group('SI-6 — out of scope', () {
    test('a six-month-old is fine; a six-week-old never starts an assessment', () async {
      expect(await controller.selectPatient(_patient(ageMonths: 6)), isA<PatientSelected>());

      controller.reset();
      final state = await controller.selectPatient(_patient(ageMonths: 1));
      expect(state, isA<OutOfScope>());
      expect(await store.assessments.watchRecent().first, isEmpty);
    });
  });
}
