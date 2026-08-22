import 'package:core_referral/core_referral.dart';
import 'package:core_triage/core_triage.dart';
import 'package:uuid/uuid.dart';

import '../domain/assessment_draft.dart';
import '../domain/assessment_flow.dart';
import '../domain/records.dart';
import '../domain/repositories.dart';

/// Identity of the worker and device, stamped onto every assessment (SI-9).
class WorkerIdentity {
  const WorkerIdentity({
    required this.workerId,
    required this.workerName,
    required this.workerCode,
    required this.deviceId,
    this.contact,
  });

  final String workerId;
  final String workerName;
  final String workerCode;
  final String deviceId;
  final String? contact;
}

/// Drives the §6.3 flow and owns the two side effects the flow itself must not
/// have: evaluating the ruleset and writing to disk.
///
/// The ordering here is the safety-critical part. §6.3 requires the record to
/// be durable at RESULT_SHOWN — *before* the referral screen is drawn and long
/// before any network attempt — so a crash while the worker is reading the
/// referral cannot lose a completed assessment.
class AssessmentController {
  AssessmentController({
    required this.store,
    required this.ruleset,
    required this.identity,
    required this.appVersion,
    required this.locale,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final ClinicalStore store;
  final RuleSet ruleset;
  final WorkerIdentity identity;
  final String appVersion;
  final String locale;
  final Uuid _uuid;
  final DateTime Function() _clock;

  AssessmentState _state = const Idle();
  AssessmentState get state => _state;

  ReferralNote? _referral;
  ReferralNote? get referral => _referral;

  ReferralTicket? _ticket;

  /// Priority 2 — the offline referral ticket, available once the assessment
  /// has been finalised.
  ReferralTicket? get ticket => _ticket;

  String? _assessmentId;

  /// Applies a pure flow event.
  AssessmentState dispatch(AssessmentEvent event) => _state = AssessmentFlow.transition(_state, event);

  void reset() {
    _state = const Idle();
    _referral = null;
    _ticket = null;
    _assessmentId = null;
  }

  Future<AssessmentState> selectPatient(PatientRecord patient) async =>
      dispatch(SelectPatient(patient));

  /// Runs the deterministic engine and moves to the resulting state.
  ///
  /// If the band is a decision, the record is persisted here, as
  /// DRAFT_COMPLETE, together with its outbox row (§6.3, SI-8).
  Future<AssessmentState> evaluate() async {
    final current = _state;
    final draft = switch (current) {
      VitalsCapture(:final draft) => draft,
      NeedsMoreInfo(:final draft) => draft,
      Evaluating(:final draft) => draft,
      _ => throw IllegalTransition(current, const VitalsComplete()),
    };

    if (current is! Evaluating) {
      dispatch(current is NeedsMoreInfo ? const VitalsComplete() : const VitalsComplete());
    }

    final result = TriageEngine.evaluate(
      assessment: draft.toEngineAssessment(),
      ruleset: ruleset,
      locale: _engineLocale,
    );

    final next = dispatch(EvaluationCompleted(result));

    if (next is ResultShown) {
      await _persistDraftComplete(next);
    }
    return _state;
  }

  /// SI-4. Re-evaluates with the override set; the band can only go up.
  Future<AssessmentState> escalateToRed({String? note}) async {
    dispatch(EscalateToRed(note: note));
    return evaluate();
  }

  /// Builds the referral note from the record that is already on disk.
  Future<AssessmentState> generateReferral() async {
    final current = _state;
    if (current is! ResultShown) {
      throw IllegalTransition(current, const ReferralBuilt(''));
    }

    final note = ReferralNoteBuilder.build(
      document: _documentFor(current.draft),
      result: current.result,
      context: ReferralContext(
        patientLocalCode: current.draft.patient.localCode,
        patientName: current.draft.patient.name,
        workerName: identity.workerName,
        workerCode: identity.workerCode,
        workerContact: identity.contact,
        generatedAt: _clock(),
        appVersion: appVersion,
      ),
      locale: locale,
    );
    _referral = note;
    return dispatch(ReferralBuilt(note.plainText));
  }

  /// Flips the stored record to FINAL and completes the flow. Still no network.
  Future<AssessmentState> confirmSaved() async {
    final current = _state;
    if (current is! ReferralGenerated) {
      throw IllegalTransition(current, const Persisted(''));
    }
    final id = _assessmentId;
    if (id == null) {
      throw StateError('No assessment was persisted at RESULT_SHOWN — refusing to complete the flow.');
    }

    await store.assessments.markFinal(id);

    // Priority 2 — issue the ticket once the record is final, so a code is
    // never handed to a family for an assessment that was abandoned. Issuance
    // is idempotent, so a retry after a crash reuses the same code.
    final record = await store.assessments.findById(id);
    if (record != null) {
      _ticket = await store.tickets.issueFor(
        assessment: record,
        patient: current.draft.patient,
      );
    }

    if (current.draft.followupId != null) {
      await store.followups.completeWith(followupId: current.draft.followupId!, assessmentId: id);
    }
    return dispatch(Persisted(id));
  }

  Future<void> _persistDraftComplete(ResultShown state) async {
    // Escalation re-evaluates, so the same assessment can reach RESULT_SHOWN
    // twice. Supersede rather than rewrite: SI-7 forbids editing the first row.
    final previousId = _assessmentId;
    final id = _uuid.v4();
    final document = _documentFor(state.draft, assessmentId: id, supersedesId: previousId);

    final referralText = ReferralNoteBuilder.build(
      document: document,
      result: state.result,
      context: ReferralContext(
        patientLocalCode: state.draft.patient.localCode,
        workerName: identity.workerName,
        workerCode: identity.workerCode,
        workerContact: identity.contact,
        generatedAt: _clock(),
        appVersion: appVersion,
      ),
      locale: locale,
    ).plainText;

    final record = AssessmentRecord(
      document: document,
      result: state.result,
      referralText: referralText,
      status: AssessmentStatus.draftComplete,
    );

    if (previousId == null) {
      await store.assessments.saveDraftComplete(record);
    } else {
      await store.assessments.supersede(supersededId: previousId, replacement: record);
    }
    _assessmentId = id;
  }

  ClinicalAssessmentDocument _documentFor(
    AssessmentDraft draft, {
    String? assessmentId,
    String? supersedesId,
  }) => draft.toDocument(
    assessmentId: assessmentId ?? _assessmentId ?? _uuid.v4(),
    workerId: identity.workerId,
    deviceId: identity.deviceId,
    createdAtDevice: _clock(),
    supersedesId: supersedesId,
    versions: VersionStamp(
      app: appVersion,
      ruleset: ruleset.version,
      engine: TriageEngine.version,
      extractor: draft.capture.transcriptRaw == null ? 'none' : '1.0.0',
      asrModel: draft.capture.transcriptRaw == null ? 'none' : draft.capture.language,
    ),
  );

  /// The engine ships reasons in en/hi/mr; anything else falls back to English.
  String get _engineLocale {
    final language = locale.split(RegExp('[-_]')).first;
    return const ['en', 'hi', 'mr'].contains(language) ? language : 'en';
  }
}
