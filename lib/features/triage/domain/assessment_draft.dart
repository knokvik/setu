import 'package:core_triage/core_triage.dart';

import 'records.dart';

/// The clinical draft as it accumulates across the assessment screens.
///
/// This is the one place where a UI answer becomes a clinical field, so it is
/// also where SI-5 and SI-3 are enforced:
///
///   * anything the extractor produced is stored as `EXTRACTED_UNCONFIRMED`
///     and is invisible to the engine until a human confirms it;
///   * an unanswered question is absent from the map, never recorded as "NO".
///     "We did not ask" and "the answer was no" are different clinical facts,
///     and collapsing them is how a sick child gets a GREEN band.
class AssessmentDraft {
  const AssessmentDraft({
    required this.patient,
    required this.fields,
    this.encounterType = EncounterType.initial,
    this.followupId,
    this.previousBand,
    this.symptomsImproved,
    this.capture = const CaptureMetadata(),
    this.workerOverride = const WorkerOverride(),
    this.workerNotes,
    this.audioPath,
  });

  factory AssessmentDraft.forPatient(
    PatientRecord patient, {
    EncounterType encounterType = EncounterType.initial,
    String? followupId,
    String? previousBand,
    String language = 'hi-IN',
  }) => AssessmentDraft(
    patient: patient,
    fields: const {},
    encounterType: encounterType,
    followupId: followupId,
    previousBand: previousBand,
    capture: CaptureMetadata(language: language),
  );

  final PatientRecord patient;
  final Map<String, SourcedValue> fields;
  final EncounterType encounterType;
  final String? followupId;
  final String? previousBand;
  final bool? symptomsImproved;
  final CaptureMetadata capture;
  final WorkerOverride workerOverride;
  final String? workerNotes;
  final String? audioPath;

  AssessmentDraft copyWith({
    Map<String, SourcedValue>? fields,
    CaptureMetadata? capture,
    WorkerOverride? workerOverride,
    String? workerNotes,
    String? audioPath,
    bool? symptomsImproved,
  }) => AssessmentDraft(
    patient: patient,
    fields: fields ?? this.fields,
    encounterType: encounterType,
    followupId: followupId,
    previousBand: previousBand,
    symptomsImproved: symptomsImproved ?? this.symptomsImproved,
    capture: capture ?? this.capture,
    workerOverride: workerOverride ?? this.workerOverride,
    workerNotes: workerNotes ?? this.workerNotes,
    audioPath: audioPath ?? this.audioPath,
  );

  AssessmentDraft withField(String path, SourcedValue value) =>
      copyWith(fields: {...fields, path: value});

  /// SI-5 — extractor output lands as a draft, never as an answer.
  AssessmentDraft withExtraction({
    required Map<String, SourcedValue> fields,
    required String transcript,
    required double confidence,
  }) {
    final drafted = <String, SourcedValue>{
      for (final entry in fields.entries)
        entry.key: SourcedValue(value: entry.value.value, source: ClinicalSource.extractedUnconfirmed),
    };
    return copyWith(
      // Confirmed and measured values already collected win over a later
      // extraction: a human answer is never overwritten by the model.
      fields: {...drafted, ...this.fields},
      capture: CaptureMetadata(
        inputMode: InputMode.voice,
        language: capture.language,
        transcriptRaw: transcript,
        transcriptConfidence: confidence,
        audioRetained: capture.audioRetained,
      ),
    );
  }

  /// The human gate (§9.6). Values the worker accepted become engine-visible;
  /// values they rejected are dropped rather than demoted to "NO".
  AssessmentDraft withConfirmedFields(Map<String, SourcedValue> confirmed) {
    final merged = Map<String, SourcedValue>.from(fields);
    for (final entry in confirmed.entries) {
      if (entry.value.source == ClinicalSource.extractedUnconfirmed) {
        throw StateError(
          'A confirmed field may not carry EXTRACTED_UNCONFIRMED (SI-5): ${entry.key}',
        );
      }
      merged[entry.key] = entry.value;
    }
    // Anything still unconfirmed after the gate stays unconfirmed and therefore
    // stays invisible to the engine.
    return copyWith(
      fields: merged,
      capture: CaptureMetadata(
        inputMode: capture.transcriptRaw == null ? InputMode.manual : InputMode.mixed,
        language: capture.language,
        transcriptRaw: capture.transcriptRaw,
        transcriptConfidence: capture.transcriptConfidence,
        audioRetained: capture.audioRetained,
      ),
    );
  }

  /// SI-4. Escalation only; there is no inverse method by design.
  AssessmentDraft withEscalation(String? note) =>
      copyWith(workerOverride: WorkerOverride(escalateToRed: true, note: note));

  /// Fields still needed before the engine can decide.
  ///
  /// Defaults to every field a RED rule requires, because anything less leaves
  /// a RED rule unable to be ruled out and the engine keeps returning
  /// NEEDS_MORE_INFO (SI-3). Pass [requiredFields] to drive this from the
  /// loaded ruleset rather than the bundled constant.
  List<String> outstandingQuestions({List<String>? requiredFields}) {
    final missing = <String>[];
    for (final path in requiredFields ?? FieldPaths.redRequiredFields) {
      final value = fields[path];
      // NOT_AVAILABLE counts as answered: the worker tried (§10.7).
      if (value == null || (!value.isKnown && !value.isUnobtainable)) missing.add(path);
    }
    return missing;
  }

  List<String> get outstandingMandatoryQuestions => outstandingQuestions();

  bool isReadyToEvaluate({List<String>? requiredFields}) =>
      outstandingQuestions(requiredFields: requiredFields).isEmpty;

  /// Fields the worker declared unobtainable — the §10.7 floor inputs.
  List<String> get unobtainableFields =>
      (fields.entries.where((entry) => entry.value.isUnobtainable).map((entry) => entry.key).toList())..sort();

  ClinicalAssessment toEngineAssessment() => ClinicalAssessment(
    ageMonths: patient.ageMonths,
    sex: patient.sex,
    fields: fields,
    workerOverride: workerOverride,
    previousBand: previousBand,
    symptomsImproved: symptomsImproved,
  );

  ClinicalAssessmentDocument toDocument({
    required String assessmentId,
    required String workerId,
    required String deviceId,
    required DateTime createdAtDevice,
    required VersionStamp versions,
    String? supersedesId,
  }) => ClinicalAssessmentDocument(
    assessmentId: assessmentId,
    patientId: patient.id,
    workerId: workerId,
    deviceId: deviceId,
    createdAtDevice: createdAtDevice,
    supersedesId: supersedesId,
    encounterType: encounterType,
    followupId: followupId,
    patient: PatientDemographics(
      ageMonths: patient.ageMonths,
      sex: patient.sex,
      village: patient.village,
      caregiverContact: patient.caregiverContact,
    ),
    fields: fields,
    capture: capture,
    workerOverride: workerOverride,
    workerNotes: workerNotes,
    versions: versions,
    previousBand: previousBand,
    symptomsImproved: symptomsImproved,
  );
}
