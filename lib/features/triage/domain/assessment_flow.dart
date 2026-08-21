import 'package:core_triage/core_triage.dart';

import 'assessment_draft.dart';
import 'records.dart';

/// Assessment flow state machine (architecture.md §6.3).
///
/// Every screen in the assessment is a state here, and the only way to move
/// between them is [AssessmentFlow.transition]. Two rules from §6.3 are worth
/// stating in one place, because both are safety properties rather than UX
/// preferences:
///
///   * `RESULT_SHOWN` is reachable only from `EVALUATING`, and only with a band
///     the engine treats as a decision. A screen cannot invent a band.
///   * `PERSISTED_QUEUED` is terminal and must be reached before the UI leaves
///     the flow, so a finished assessment is never lost to a back button.

sealed class AssessmentState {
  const AssessmentState();

  /// Human-readable name used in logs and tests. Matches the §6.3 diagram.
  String get name;

  /// Terminal states accept no further events.
  bool get isTerminal => false;
}

class Idle extends AssessmentState {
  const Idle();
  @override
  String get name => 'IDLE';
}

class PatientSelected extends AssessmentState {
  const PatientSelected(this.patient);
  final PatientRecord patient;
  @override
  String get name => 'PATIENT_SELECTED';
}

/// SI-6. Terminal: the engine must not attempt a band for these children.
class OutOfScope extends AssessmentState {
  const OutOfScope({required this.patient, required this.reason});
  final PatientRecord patient;
  final String reason;
  @override
  String get name => 'OUT_OF_SCOPE';
  @override
  bool get isTerminal => true;
}

class CaptureModeChoice extends AssessmentState {
  const CaptureModeChoice(this.draft);
  final AssessmentDraft draft;
  @override
  String get name => 'CAPTURE_MODE_CHOICE';
}

class Recording extends AssessmentState {
  const Recording(this.draft, {this.elapsed = Duration.zero});
  final AssessmentDraft draft;
  final Duration elapsed;
  @override
  String get name => 'RECORDING';
}

class Transcribing extends AssessmentState {
  const Transcribing(this.draft, {required this.audioPath});
  final AssessmentDraft draft;
  final String audioPath;
  @override
  String get name => 'TRANSCRIBING';
}

class ExtractedDraft extends AssessmentState {
  const ExtractedDraft(this.draft);
  final AssessmentDraft draft;
  @override
  String get name => 'EXTRACTED_DRAFT';
}

/// Reached when ASR fails, confidence is too low, or the worker chose manual.
class ManualFallback extends AssessmentState {
  const ManualFallback(this.draft, {this.reason});
  final AssessmentDraft draft;
  final String? reason;
  @override
  String get name => 'MANUAL_FALLBACK';
}

/// SI-5. Extracted values are drafts until a human accepts them here.
class Confirmation extends AssessmentState {
  const Confirmation(this.draft);
  final AssessmentDraft draft;
  @override
  String get name => 'CONFIRMATION';
}

/// SI-3 / §10.5. Always asked, regardless of what the transcript said.
class MandatoryQuestions extends AssessmentState {
  const MandatoryQuestions(this.draft, {this.outstanding = const [], this.index = 0});
  final AssessmentDraft draft;

  /// When re-entered from NEEDS_MORE_INFO, exactly the engine's blocking list.
  final List<String> outstanding;
  final int index;

  @override
  String get name => 'MANDATORY_QUESTIONS';

  List<String> get questions => outstanding.isEmpty ? FieldPaths.redRequiredFields : outstanding;
  String? get currentQuestion => index < questions.length ? questions[index] : null;
  bool get isComplete => index >= questions.length;
}

class VitalsCapture extends AssessmentState {
  const VitalsCapture(this.draft, {this.outstanding = const []});
  final AssessmentDraft draft;
  final List<String> outstanding;
  @override
  String get name => 'VITALS_CAPTURE';
}

class Evaluating extends AssessmentState {
  const Evaluating(this.draft);
  final AssessmentDraft draft;
  @override
  String get name => 'EVALUATING';
}

/// SI-3. Not a band — a routing state that names exactly what to go and ask.
class NeedsMoreInfo extends AssessmentState {
  const NeedsMoreInfo(this.draft, {required this.blockingQuestions});
  final AssessmentDraft draft;
  final List<String> blockingQuestions;
  @override
  String get name => 'NEEDS_MORE_INFO';

  /// Vitals live on their own screen, so route the worker to the right one.
  bool get isVitalsQuestion =>
      blockingQuestions.every((path) => path.startsWith('vitals.'));
}

class ResultShown extends AssessmentState {
  const ResultShown({required this.draft, required this.result});
  final AssessmentDraft draft;
  final ClinicalTriageResult result;
  @override
  String get name => 'RESULT_SHOWN';
}

class ReferralGenerated extends AssessmentState {
  const ReferralGenerated({
    required this.draft,
    required this.result,
    required this.referralText,
  });
  final AssessmentDraft draft;
  final ClinicalTriageResult result;
  final String referralText;
  @override
  String get name => 'REFERRAL_GENERATED';
}

/// Terminal. The record is durable and queued; the network has not been touched.
class PersistedQueued extends AssessmentState {
  const PersistedQueued({required this.assessmentId, required this.result});
  final String assessmentId;
  final ClinicalTriageResult result;
  @override
  String get name => 'PERSISTED_QUEUED';
  @override
  bool get isTerminal => true;
}

// ── Events ──────────────────────────────────────────────────────────────────

sealed class AssessmentEvent {
  const AssessmentEvent();
}

class SelectPatient extends AssessmentEvent {
  const SelectPatient(this.patient);
  final PatientRecord patient;
}

class BeginAssessment extends AssessmentEvent {
  const BeginAssessment({this.encounterType = EncounterType.initial, this.followupId, this.previousBand});
  final EncounterType encounterType;
  final String? followupId;
  final String? previousBand;
}

class ChooseVoice extends AssessmentEvent {
  const ChooseVoice();
}

class ChooseManual extends AssessmentEvent {
  const ChooseManual();
}

class RecordingTicked extends AssessmentEvent {
  const RecordingTicked(this.elapsed);
  final Duration elapsed;
}

class RecordingFinished extends AssessmentEvent {
  const RecordingFinished(this.audioPath);
  final String audioPath;
}

class TranscriptionSucceeded extends AssessmentEvent {
  const TranscriptionSucceeded({required this.fields, required this.transcript, required this.confidence});
  final Map<String, SourcedValue> fields;
  final String transcript;
  final double confidence;
}

/// ASR failed, or confidence fell below the §8.3 floor.
class TranscriptionFailed extends AssessmentEvent {
  const TranscriptionFailed(this.reason);
  final String reason;
}

class FieldsConfirmed extends AssessmentEvent {
  const FieldsConfirmed(this.fields);

  /// Only CONFIRMED_BY_WORKER / GUIDED_ANSWER / MEASURED / NOT_AVAILABLE
  /// values may appear here (SI-5).
  final Map<String, SourcedValue> fields;
}

class AnswerQuestion extends AssessmentEvent {
  const AnswerQuestion({required this.path, required this.value});
  final String path;
  final SourcedValue value;
}

class QuestionsComplete extends AssessmentEvent {
  const QuestionsComplete();
}

class RecordVital extends AssessmentEvent {
  const RecordVital({required this.path, required this.value});
  final String path;
  final SourcedValue value;
}

/// §10.7 — the worker declares a measurement unobtainable. Floors at YELLOW
/// rather than blocking the workflow.
class MarkVitalUnobtainable extends AssessmentEvent {
  const MarkVitalUnobtainable(this.path);
  final String path;
}

class VitalsComplete extends AssessmentEvent {
  const VitalsComplete();
}

class EvaluationCompleted extends AssessmentEvent {
  const EvaluationCompleted(this.result);
  final ClinicalTriageResult result;
}

/// SI-4. Available from the result screen and nowhere reversible.
class EscalateToRed extends AssessmentEvent {
  const EscalateToRed({this.note});
  final String? note;
}

class ReferralBuilt extends AssessmentEvent {
  const ReferralBuilt(this.referralText);
  final String referralText;
}

class Persisted extends AssessmentEvent {
  const Persisted(this.assessmentId);
  final String assessmentId;
}

class AbandonAssessment extends AssessmentEvent {
  const AbandonAssessment();
}

/// Raised when a caller attempts a transition the flow does not permit.
class IllegalTransition implements Exception {
  const IllegalTransition(this.state, this.event);
  final AssessmentState state;
  final AssessmentEvent event;

  @override
  String toString() =>
      'IllegalTransition: ${event.runtimeType} is not legal in ${state.name} (architecture.md §6.3)';
}

// ── Transition function ─────────────────────────────────────────────────────

abstract final class AssessmentFlow {
  /// The single legal way to move through the assessment.
  ///
  /// Anything not enumerated here throws rather than silently doing nothing,
  /// so a wiring mistake surfaces in a test instead of in a village.
  static AssessmentState transition(AssessmentState state, AssessmentEvent event) {
    if (state.isTerminal) throw IllegalTransition(state, event);

    // Abandoning is legal from any non-terminal state except once the result
    // exists: from RESULT_SHOWN onward the record must be persisted (§6.3).
    if (event is AbandonAssessment) {
      if (state is ResultShown || state is ReferralGenerated) {
        throw IllegalTransition(state, event);
      }
      return const Idle();
    }

    return switch ((state, event)) {
      (Idle(), SelectPatient(:final patient)) => _afterPatientSelected(patient),

      (PatientSelected(:final patient), BeginAssessment(:final encounterType, :final followupId, :final previousBand)) =>
        CaptureModeChoice(AssessmentDraft.forPatient(
          patient,
          encounterType: encounterType,
          followupId: followupId,
          previousBand: previousBand,
        )),

      (CaptureModeChoice(:final draft), ChooseVoice()) => Recording(draft),
      (CaptureModeChoice(:final draft), ChooseManual()) => ManualFallback(draft, reason: 'worker chose manual entry'),

      (Recording(:final draft), RecordingTicked(:final elapsed)) => Recording(draft, elapsed: elapsed),
      (Recording(:final draft), RecordingFinished(:final audioPath)) => Transcribing(draft, audioPath: audioPath),
      (Recording(:final draft), TranscriptionFailed(:final reason)) => ManualFallback(draft, reason: reason),

      (Transcribing(:final draft), TranscriptionSucceeded(:final fields, :final transcript, :final confidence)) =>
        ExtractedDraft(draft.withExtraction(fields: fields, transcript: transcript, confidence: confidence)),
      (Transcribing(:final draft), TranscriptionFailed(:final reason)) => ManualFallback(draft, reason: reason),

      // Both capture paths converge on the human gate.
      (ExtractedDraft(:final draft), ChooseManual()) => ManualFallback(draft),
      (ExtractedDraft(:final draft), QuestionsComplete()) => Confirmation(draft),

      (ManualFallback(:final draft), QuestionsComplete()) => MandatoryQuestions(draft),
      (ManualFallback(:final draft), AnswerQuestion(:final path, :final value)) =>
        ManualFallback(draft.withField(path, value)),

      (Confirmation(:final draft), FieldsConfirmed(:final fields)) =>
        MandatoryQuestions(draft.withConfirmedFields(fields)),
      (Confirmation(:final draft), ChooseManual()) => ManualFallback(draft),

      (MandatoryQuestions(:final draft, :final outstanding, :final index), AnswerQuestion(:final path, :final value)) =>
        MandatoryQuestions(draft.withField(path, value), outstanding: outstanding, index: index + 1),
      // §10.7 — a measurement can be declared unobtainable wherever it is asked,
      // not only on the dedicated vitals screen.
      (MandatoryQuestions(:final draft, :final outstanding, :final index), MarkVitalUnobtainable(:final path)) =>
        MandatoryQuestions(
          draft.withField(path, const SourcedValue.notAvailable()),
          outstanding: outstanding,
          index: index + 1,
        ),
      (NeedsMoreInfo(:final draft, :final blockingQuestions), MarkVitalUnobtainable(:final path)) =>
        NeedsMoreInfo(
          draft.withField(path, const SourcedValue.notAvailable()),
          blockingQuestions: blockingQuestions.where((question) => question != path).toList(),
        ),
      (MandatoryQuestions(:final draft, :final outstanding), QuestionsComplete()) =>
        VitalsCapture(draft, outstanding: outstanding.where((path) => path.startsWith('vitals.')).toList()),

      (VitalsCapture(:final draft, :final outstanding), RecordVital(:final path, :final value)) =>
        VitalsCapture(draft.withField(path, value), outstanding: outstanding),
      (VitalsCapture(:final draft, :final outstanding), MarkVitalUnobtainable(:final path)) =>
        VitalsCapture(draft.withField(path, const SourcedValue.notAvailable()), outstanding: outstanding),
      (VitalsCapture(:final draft), VitalsComplete()) => Evaluating(draft),

      (Evaluating(:final draft), EvaluationCompleted(:final result)) => _afterEvaluation(draft, result),

      // The engine asked for more information: go back to the right screen
      // carrying exactly its blocking list (§6.3).
      (NeedsMoreInfo(:final draft, :final blockingQuestions), QuestionsComplete()) =>
        blockingQuestions.every((path) => path.startsWith('vitals.'))
            ? VitalsCapture(draft, outstanding: blockingQuestions)
            : MandatoryQuestions(draft, outstanding: blockingQuestions),
      (NeedsMoreInfo(:final draft, :final blockingQuestions), AnswerQuestion(:final path, :final value)) =>
        NeedsMoreInfo(draft.withField(path, value),
            blockingQuestions: blockingQuestions.where((question) => question != path).toList()),
      (NeedsMoreInfo(:final draft), VitalsComplete()) => Evaluating(draft),

      // SI-4: escalation re-enters evaluation with the override set. There is
      // deliberately no event that lowers a band.
      (ResultShown(:final draft), EscalateToRed(:final note)) => Evaluating(draft.withEscalation(note)),
      (ResultShown(:final draft, :final result), ReferralBuilt(:final referralText)) =>
        ReferralGenerated(draft: draft, result: result, referralText: referralText),

      (ReferralGenerated(:final result), Persisted(:final assessmentId)) =>
        PersistedQueued(assessmentId: assessmentId, result: result),

      _ => throw IllegalTransition(state, event),
    };
  }

  static AssessmentState _afterPatientSelected(PatientRecord patient) => patient.isInClinicalScope
      ? PatientSelected(patient)
      : OutOfScope(
          patient: patient,
          reason: 'Age ${patient.ageMonths} months is outside the 2–59 month scope of this tool.',
        );

  /// §6.3 — RESULT_SHOWN is reachable only with a band that is a decision.
  /// NEEDS_MORE_INFO and OUT_OF_SCOPE route elsewhere.
  static AssessmentState _afterEvaluation(AssessmentDraft draft, ClinicalTriageResult result) =>
      switch (result.band) {
        TriageBand.needsMoreInfo => NeedsMoreInfo(draft, blockingQuestions: result.blockingQuestions),
        TriageBand.outOfScope => OutOfScope(
          patient: draft.patient,
          reason: 'Age ${draft.patient.ageMonths} months is outside the 2–59 month scope of this tool.',
        ),
        _ => ResultShown(draft: draft, result: result),
      };
}
