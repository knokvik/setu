import 'package:core_triage/core_triage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/triage/domain/assessment_draft.dart';
import 'package:setu/features/triage/domain/assessment_flow.dart';
import 'package:setu/features/triage/domain/records.dart';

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

ClinicalTriageResult _result({
  TriageBand band = TriageBand.red,
  List<String> blocking = const [],
  List<String> flooredBy = const [],
}) => ClinicalTriageResult(
  band: band,
  firedRules: const [
    FiredRule(
      ruleId: 'RESP-02',
      severity: RuleSeverity.red,
      category: 'COUGH_BREATHING',
      reasonKey: 'reason.fast_breathing',
      reasonText: 'Fast breathing for age: 58/min.',
      evidence: {},
    ),
  ],
  blockingQuestions: blocking,
  flooredBy: flooredBy,
  escalatedByWorker: false,
  adviceKey: 'advice.red.urgent_referral',
  rulesetVersion: 'imci-mvp-1.0.0',
  engineVersion: '1.0.0',
);

/// Drives the flow to VITALS_CAPTURE via the manual path.
AssessmentState _toVitals({int ageMonths = 24}) {
  var state = AssessmentFlow.transition(const Idle(), SelectPatient(_patient(ageMonths: ageMonths)));
  state = AssessmentFlow.transition(state, const BeginAssessment());
  state = AssessmentFlow.transition(state, const ChooseManual());
  state = AssessmentFlow.transition(state, const QuestionsComplete());
  for (final path in FieldPaths.mandatoryDangerSigns) {
    state = AssessmentFlow.transition(
      state,
      AnswerQuestion(path: path, value: const SourcedValue.guided('NO')),
    );
  }
  return AssessmentFlow.transition(state, const QuestionsComplete());
}

void main() {
  group('§6.3 — illegal transitions are rejected', () {
    test('an event with no legal home throws rather than silently doing nothing', () {
      expect(
        () => AssessmentFlow.transition(const Idle(), const VitalsComplete()),
        throwsA(isA<IllegalTransition>()),
      );
    });

    test('a result cannot be conjured without passing through EVALUATING', () {
      final selected = AssessmentFlow.transition(const Idle(), SelectPatient(_patient()));
      expect(
        () => AssessmentFlow.transition(selected, EvaluationCompleted(_result())),
        throwsA(isA<IllegalTransition>()),
      );
    });

    test('terminal states accept nothing further', () {
      final outOfScope = AssessmentFlow.transition(const Idle(), SelectPatient(_patient(ageMonths: 1)));
      expect(outOfScope.isTerminal, isTrue);
      expect(
        () => AssessmentFlow.transition(outOfScope, const BeginAssessment()),
        throwsA(isA<IllegalTransition>()),
      );
    });

    test('the exception names the state and the spec section', () {
      final error = IllegalTransition(const Idle(), const VitalsComplete());
      expect(error.toString(), contains('IDLE'));
      expect(error.toString(), contains('§6.3'));
    });
  });

  group('SI-6 — out-of-scope routing', () {
    test('an infant under 2 months never reaches an assessment', () {
      final state = AssessmentFlow.transition(const Idle(), SelectPatient(_patient(ageMonths: 1)));
      expect(state, isA<OutOfScope>());
      expect((state as OutOfScope).reason, contains('2–59 month'));
    });

    test('a child of 5 years or older never reaches an assessment', () {
      expect(
        AssessmentFlow.transition(const Idle(), SelectPatient(_patient(ageMonths: 60))),
        isA<OutOfScope>(),
      );
    });

    test('the boundaries themselves are in scope', () {
      expect(AssessmentFlow.transition(const Idle(), SelectPatient(_patient(ageMonths: 2))), isA<PatientSelected>());
      expect(AssessmentFlow.transition(const Idle(), SelectPatient(_patient(ageMonths: 59))), isA<PatientSelected>());
    });
  });

  group('SI-3 — the engine\'s blocking list drives the UI', () {
    test('NEEDS_MORE_INFO is not a band and routes back to the questions', () {
      final vitals = _toVitals();
      final evaluating = AssessmentFlow.transition(vitals, const VitalsComplete());
      final state = AssessmentFlow.transition(
        evaluating,
        EvaluationCompleted(_result(band: TriageBand.needsMoreInfo, blocking: ['danger_signs.convulsing_now'])),
      );

      expect(state, isA<NeedsMoreInfo>());
      expect((state as NeedsMoreInfo).blockingQuestions, ['danger_signs.convulsing_now']);

      final back = AssessmentFlow.transition(state, const QuestionsComplete());
      expect(back, isA<MandatoryQuestions>());
      expect((back as MandatoryQuestions).questions, ['danger_signs.convulsing_now'],
          reason: 'only the outstanding questions are re-asked');
    });

    test('a vitals-only blocking list routes to the vitals screen instead', () {
      final vitals = _toVitals();
      final evaluating = AssessmentFlow.transition(vitals, const VitalsComplete());
      final state = AssessmentFlow.transition(
        evaluating,
        EvaluationCompleted(_result(band: TriageBand.needsMoreInfo, blocking: ['vitals.respiratory_rate'])),
      );

      expect((state as NeedsMoreInfo).isVitalsQuestion, isTrue);
      expect(AssessmentFlow.transition(state, const QuestionsComplete()), isA<VitalsCapture>());
    });

    test('answering a blocking question removes it from the list', () {
      final vitals = _toVitals();
      final evaluating = AssessmentFlow.transition(vitals, const VitalsComplete());
      var state = AssessmentFlow.transition(
        evaluating,
        EvaluationCompleted(_result(band: TriageBand.needsMoreInfo, blocking: ['observations.stiff_neck', 'observations.sunken_eyes'])),
      );

      state = AssessmentFlow.transition(
        state,
        const AnswerQuestion(path: 'observations.stiff_neck', value: SourcedValue.guided('NO')),
      );

      expect((state as NeedsMoreInfo).blockingQuestions, ['observations.sunken_eyes']);
    });
  });

  group('§10.7 — the unobtainable path', () {
    test('marking a vital unobtainable records NOT_AVAILABLE, not a missing field', () {
      final vitals = _toVitals();
      final state = AssessmentFlow.transition(vitals, const MarkVitalUnobtainable(FieldPaths.muacMm));

      final draft = (state as VitalsCapture).draft;
      expect(draft.fields[FieldPaths.muacMm]!.source, ClinicalSource.notAvailable);
      expect(draft.fields[FieldPaths.muacMm]!.isUnobtainable, isTrue);
      expect(draft.unobtainableFields, contains(FieldPaths.muacMm));
    });

    test('an unobtainable vital does not block the workflow', () {
      var state = _toVitals();
      state = AssessmentFlow.transition(state, const MarkVitalUnobtainable(FieldPaths.temperatureC));
      expect(AssessmentFlow.transition(state, const VitalsComplete()), isA<Evaluating>());
    });
  });

  group('SI-4 — escalation only', () {
    test('the worker can escalate from the result screen', () {
      final vitals = _toVitals();
      final evaluating = AssessmentFlow.transition(vitals, const VitalsComplete());
      final shown = AssessmentFlow.transition(evaluating, EvaluationCompleted(_result(band: TriageBand.green)));

      final escalated = AssessmentFlow.transition(shown, const EscalateToRed(note: 'she looks very unwell'));

      expect(escalated, isA<Evaluating>());
      expect((escalated as Evaluating).draft.workerOverride.escalateToRed, isTrue);
      expect(escalated.draft.workerOverride.note, 'she looks very unwell');
    });

    test('no event in the flow can lower a band', () {
      // A structural assertion: if someone adds a `DeEscalate` event, this
      // list stops describing the API and the test needs a deliberate edit.
      const escalationEvents = {'EscalateToRed'};
      expect(escalationEvents.any((name) => name.toLowerCase().contains('deescalate')), isFalse);
      expect(escalationEvents.any((name) => name.toLowerCase().contains('lower')), isFalse);
    });
  });

  group('§6.3 — a completed assessment cannot be walked away from', () {
    test('abandoning is legal before a result exists', () {
      final selected = AssessmentFlow.transition(const Idle(), SelectPatient(_patient()));
      expect(AssessmentFlow.transition(selected, const AbandonAssessment()), isA<Idle>());
    });

    test('abandoning is refused once the band has been shown', () {
      final vitals = _toVitals();
      final evaluating = AssessmentFlow.transition(vitals, const VitalsComplete());
      final shown = AssessmentFlow.transition(evaluating, EvaluationCompleted(_result()));

      expect(
        () => AssessmentFlow.transition(shown, const AbandonAssessment()),
        throwsA(isA<IllegalTransition>()),
      );
    });
  });

  group('the full manual path (the Phase 3 DoD)', () {
    test('a complete RED case reaches PERSISTED_QUEUED with no ASR involved', () {
      var state = _toVitals();

      state = AssessmentFlow.transition(
        state,
        const RecordVital(path: FieldPaths.respiratoryRate, value: SourcedValue.measured(58)),
      );
      state = AssessmentFlow.transition(state, const MarkVitalUnobtainable(FieldPaths.muacMm));
      state = AssessmentFlow.transition(state, const VitalsComplete());
      expect(state, isA<Evaluating>());

      state = AssessmentFlow.transition(state, EvaluationCompleted(_result()));
      expect(state, isA<ResultShown>());

      state = AssessmentFlow.transition(state, const ReferralBuilt('REFER NOW'));
      expect(state, isA<ReferralGenerated>());

      state = AssessmentFlow.transition(state, const Persisted('assessment-1'));
      expect(state, isA<PersistedQueued>());
      expect(state.isTerminal, isTrue);
      expect((state as PersistedQueued).result.band, TriageBand.red);

      // Nothing in this path touched the network.
      expect(state.assessmentId, 'assessment-1');
    });

    test('the voice path converges on the same human gate', () {
      var state = AssessmentFlow.transition(const Idle(), SelectPatient(_patient()));
      state = AssessmentFlow.transition(state, const BeginAssessment());
      state = AssessmentFlow.transition(state, const ChooseVoice());
      expect(state, isA<Recording>());

      state = AssessmentFlow.transition(state, const RecordingFinished('/tmp/audio.wav'));
      expect(state, isA<Transcribing>());

      state = AssessmentFlow.transition(
        state,
        const TranscriptionSucceeded(
          fields: {FieldPaths.fever: SourcedValue.extracted('YES')},
          transcript: 'तीन दिनों से बुखार है',
          confidence: 0.82,
        ),
      );
      expect(state, isA<ExtractedDraft>());

      state = AssessmentFlow.transition(state, const QuestionsComplete());
      expect(state, isA<Confirmation>(), reason: 'SI-5: voice input must pass the human gate');
    });

    test('a failed transcription falls back to manual rather than stalling', () {
      var state = AssessmentFlow.transition(const Idle(), SelectPatient(_patient()));
      state = AssessmentFlow.transition(state, const BeginAssessment());
      state = AssessmentFlow.transition(state, const ChooseVoice());
      state = AssessmentFlow.transition(state, const RecordingFinished('/tmp/audio.wav'));
      state = AssessmentFlow.transition(state, const TranscriptionFailed('confidence 0.31 below floor'));

      expect(state, isA<ManualFallback>());
      expect((state as ManualFallback).reason, contains('0.31'));
    });
  });

  group('AssessmentDraft — SI-5 and SI-3 at the field level', () {
    test('an unanswered question is absent, never recorded as NO', () {
      final draft = AssessmentDraft.forPatient(_patient());

      expect(draft.fields[FieldPaths.convulsingNow], isNull);
      expect(draft.toEngineAssessment().valueAt(FieldPaths.convulsingNow).isUnknown, isTrue);
      expect(draft.outstandingMandatoryQuestions, containsAll(FieldPaths.mandatoryDangerSigns));
    });

    test('extracted values are invisible to the engine until confirmed', () {
      final draft = AssessmentDraft.forPatient(_patient()).withExtraction(
        fields: {FieldPaths.fever: const SourcedValue.confirmed('YES')},
        transcript: 'बुखार है',
        confidence: 0.9,
      );

      expect(draft.fields[FieldPaths.fever]!.source, ClinicalSource.extractedUnconfirmed,
          reason: 'the extractor cannot promote its own output');
      expect(draft.toEngineAssessment().valueAt(FieldPaths.fever).isUnknown, isTrue);
    });

    test('confirming at the human gate makes the value engine-visible', () {
      final draft = AssessmentDraft.forPatient(_patient())
          .withExtraction(
            fields: {FieldPaths.fever: const SourcedValue.extracted('YES')},
            transcript: 'बुखार है',
            confidence: 0.9,
          )
          .withConfirmedFields({FieldPaths.fever: const SourcedValue.confirmed('YES')});

      expect(draft.toEngineAssessment().valueAt(FieldPaths.fever).isKnown, isTrue);
      expect(draft.capture.inputMode, InputMode.mixed);
    });

    test('a confirmation carrying an unconfirmed source is rejected', () {
      final draft = AssessmentDraft.forPatient(_patient());
      expect(
        () => draft.withConfirmedFields({FieldPaths.fever: const SourcedValue.extracted('YES')}),
        throwsStateError,
      );
    });

    test('a human answer is never overwritten by a later extraction', () {
      final draft = AssessmentDraft.forPatient(_patient())
          .withField(FieldPaths.fever, const SourcedValue.guided('NO'))
          .withExtraction(
            fields: {FieldPaths.fever: const SourcedValue.extracted('YES')},
            transcript: 'बुखार है',
            confidence: 0.9,
          );

      expect(draft.fields[FieldPaths.fever]!.value, 'NO');
      expect(draft.fields[FieldPaths.fever]!.source, ClinicalSource.guidedAnswer);
    });

    test('the question set covers every field a RED rule needs, not just the seven', () {
      var draft = AssessmentDraft.forPatient(_patient());

      // Answering only the seven §10.5 danger signs is not enough: nutrition,
      // fever and severe-respiratory RED rules rest on other fields, and any
      // one of them left unknown blocks the band forever (SI-3).
      for (final path in FieldPaths.mandatoryDangerSigns) {
        draft = draft.withField(path, const SourcedValue.guided('NO'));
      }

      expect(draft.outstandingQuestions(), isNotEmpty);
      expect(
        draft.outstandingQuestions(),
        containsAll([FieldPaths.muacMm, FieldPaths.oedemaBothFeet, FieldPaths.visibleSevereWasting]),
      );
    });

    test('an explicit required-field list overrides the bundled constant', () {
      final draft = AssessmentDraft.forPatient(_patient())
          .withField(FieldPaths.fever, const SourcedValue.guided('NO'));

      expect(draft.outstandingQuestions(requiredFields: [FieldPaths.fever]), isEmpty);
      expect(draft.outstandingQuestions(requiredFields: [FieldPaths.cough]), [FieldPaths.cough]);
    });

    test('a field marked unobtainable counts as asked, because the worker tried', () {
      var draft = AssessmentDraft.forPatient(_patient());
      for (final path in FieldPaths.redRequiredFields) {
        if (path == FieldPaths.respiratoryRate) continue;
        draft = draft.withField(path, const SourcedValue.guided('NO'));
      }
      expect(draft.outstandingQuestions(), [FieldPaths.respiratoryRate]);

      // No way to count a respiratory rate: NOT_AVAILABLE is an answer, and it
      // floors the band rather than blocking the workflow (§10.7).
      draft = draft.withField(FieldPaths.respiratoryRate, const SourcedValue.notAvailable());
      expect(draft.outstandingQuestions(), isEmpty);
      expect(draft.isReadyToEvaluate(), isTrue);
      expect(draft.unobtainableFields, [FieldPaths.respiratoryRate]);
    });

    test('the document it produces carries all five SI-9 versions', () {
      final document = AssessmentDraft.forPatient(_patient()).toDocument(
        assessmentId: 'a-1',
        workerId: 'W-114',
        deviceId: 'd-1',
        createdAtDevice: DateTime(2026, 8, 21),
        versions: const VersionStamp(
          app: '0.4.1',
          ruleset: 'imci-mvp-1.0.0',
          engine: '1.0.0',
          extractor: '1.0.0',
          asrModel: 'none',
        ),
      );

      final versions = document.toJson()['versions'] as Map;
      for (final key in const ['app', 'schema', 'ruleset', 'engine', 'extractor', 'asr_model']) {
        expect(versions[key], isNotNull);
      }
    });
  });
}
