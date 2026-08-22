import 'dart:async';

import 'package:core_extraction/core_extraction.dart';
import 'package:core_referral/core_referral.dart';
import 'package:core_triage/core_triage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../localization/locale_provider.dart';
import '../application/assessment_controller.dart';
import '../data/services/audio_recorder_service.dart';
import '../data/services/permission_service.dart';
import '../data/services/lexicon_service.dart';
import '../data/services/speech_to_text_service.dart';
import '../domain/assessment_flow.dart';
import '../domain/records.dart';
import '../domain/repositories.dart';
import '../../voice/application/form_voice_controller.dart';
import '../../voice/application/live_talk_controller.dart';
import '../../voice/application/mic_router.dart';
import '../../../services/asr_service.dart';
import '../../../services/asr_service_factory.dart';
import '../../../services/model_repository.dart';

/// The encrypted local store. Opened once in `main()` and injected here, the
/// same way `sharedPreferencesProvider` is: opening a SQLCipher database is
/// async and failing it must stop the app, not surface as a loading spinner.
final clinicalStoreProvider = Provider<ClinicalStore>((ref) {
  throw StateError('clinicalStoreProvider must be overridden in main()');
});

/// The ruleset actually loaded from assets. Injected so every screen and the
/// engine agree on one version (SI-9).
final rulesetProvider = Provider<RuleSet>((ref) {
  throw StateError('rulesetProvider must be overridden in main()');
});

/// Who is using this device. Persisted in `sync_state` on first run.
final workerIdentityProvider = Provider<WorkerIdentity>((ref) {
  throw StateError('workerIdentityProvider must be overridden in main()');
});

final patientsProvider = StreamProvider<List<PatientRecord>>(
  (ref) => ref.watch(clinicalStoreProvider).patients.watchPatients(),
);

/// Priority 3 #18 — local patient search. Offline, because finding last
/// month's patient is a field task.
final patientSearchQueryProvider = NotifierProvider<PatientSearchQuery, String>(
  PatientSearchQuery.new,
);

class PatientSearchQuery extends Notifier<String> {
  @override
  String build() => '';
  void set(String query) => state = query;
}

final patientSearchProvider = StreamProvider<List<PatientRecord>>(
  (ref) => ref
      .watch(clinicalStoreProvider)
      .patients
      .search(ref.watch(patientSearchQueryProvider)),
);

final recentAssessmentsProvider = StreamProvider<List<AssessmentRecord>>(
  (ref) => ref.watch(clinicalStoreProvider).assessments.watchRecent(),
);

/// A saved case joined with the patient it belongs to, for list surfaces.
///
/// The stored assessment deliberately carries demographics but not a name
/// (§7.1), so the display label has to come from the patient record.
class CaseSummary {
  const CaseSummary({required this.record, this.patient});

  final AssessmentRecord record;
  final PatientRecord? patient;

  String get displayLabel => patient?.displayLabel ?? record.patientId;
  String? get localCode => patient?.localCode;
  TriageBand get band => record.band;
  DateTime get createdAt => record.createdAt;
  int get ageMonths => record.document.patient.ageMonths;

  /// The highest-severity reason, which is what a list row should show.
  String get primaryReason =>
      record.result.firedRules.isEmpty ? '' : record.result.firedRules.first.reasonText;
}

final recentCasesProvider = StreamProvider<List<CaseSummary>>((ref) {
  final store = ref.watch(clinicalStoreProvider);
  return store.assessments.watchRecent().asyncMap((records) async {
    final patients = <String, PatientRecord?>{};
    for (final record in records) {
      patients[record.patientId] ??= await store.patients.findById(record.patientId);
    }
    return [
      for (final record in records)
        CaseSummary(record: record, patient: patients[record.patientId]),
    ];
  });
});

/// Drives the "Offline · N pending" chip (§6.4). Offline is normal, so this is
/// a count, never an error state.
final pendingSyncCountProvider = StreamProvider<int>(
  (ref) => ref.watch(clinicalStoreProvider).assessments.watchPendingCount(),
);

final openFollowupsProvider = StreamProvider<List<FollowupRecord>>(
  (ref) => ref.watch(clinicalStoreProvider).followups.watchOpen(),
);

/// Everything currently in the outbox, for the §12.6 status list.
final outboxEntriesProvider = StreamProvider<List<OutboxEntry>>(
  (ref) => ref.watch(clinicalStoreProvider).outbox.watchAll(),
);

/// Rows that will never send without a human looking at them (§12.4).
final needsAttentionProvider = StreamProvider<List<OutboxEntry>>(
  (ref) => ref.watch(clinicalStoreProvider).outbox.watchNeedsAttention(),
);

final permissionServiceProvider = Provider<PermissionService>((ref) => PermissionService());

final audioRecorderProvider = Provider<AudioRecorderService>((ref) {
  final service = AudioRecorderService();
  ref.onDispose(service.dispose);
  return service;
});

/// The one owner of the on-device model pack. Nothing else may touch the
/// models directory; engines receive `ModelRepository.getModelPath()`.
final modelRepositoryProvider = Provider<ModelRepository>((ref) {
  final repository = ModelRepository();
  unawaited(repository.refresh());
  ref.onDispose(() => unawaited(repository.dispose()));
  return repository;
});

final modelRepositoryStateProvider = StreamProvider<ModelRepositoryState>((ref) async* {
  final repository = ref.watch(modelRepositoryProvider);
  yield repository.state;
  yield* repository.states;
});

/// The engine for this build. A release build always gets the on-device ONNX
/// implementation; see `AsrServiceFactory`.
final asrServiceProvider = Provider<AsrService>((ref) =>
    AsrServiceFactory.create(modelRepository: ref.watch(modelRepositoryProvider)));

final speechToTextProvider = Provider<SpeechToTextService>(
  (ref) => AsrSpeechToTextService(ref.watch(asrServiceProvider)),
);

final micRouterProvider = Provider<MicRouter>((ref) => MicRouter(
  recorder: ref.watch(audioRecorderProvider),
  speech: ref.watch(speechToTextProvider),
));

final formVoiceControllerProvider = ChangeNotifierProvider<FormVoiceController>((ref) =>
    FormVoiceController(router: ref.watch(micRouterProvider)));

final liveTalkControllerProvider = ChangeNotifierProvider<LiveTalkController>((ref) =>
    LiveTalkController(router: ref.watch(micRouterProvider)));

/// The bundled clinical lexicon (§9.3). Null until it loads; the voice path
/// simply skips extraction until then rather than blocking the assessment.
final lexiconProvider = FutureProvider<Lexicon>(
  (ref) => const BundledLexiconService().load(),
);

final extractorProvider = FutureProvider<ClinicalExtractor>(
  (ref) async => ClinicalExtractor(await ref.watch(lexiconProvider.future)),
);

/// The live assessment. One per flow; reset when the worker starts a new one.
final assessmentSessionProvider =
    NotifierProvider<AssessmentSession, AssessmentState>(AssessmentSession.new);

class AssessmentSession extends Notifier<AssessmentState> {
  late final AssessmentController _controller;

  @override
  AssessmentState build() {
    _controller = AssessmentController(
      store: ref.watch(clinicalStoreProvider),
      ruleset: ref.watch(rulesetProvider),
      identity: ref.watch(workerIdentityProvider),
      appVersion: AppConstants.appVersion,
      locale: ref.watch(localeProvider).languageCode,
    );
    return _controller.state;
  }

  AssessmentController get controller => _controller;

  /// The referral note, once RESULT_SHOWN has been passed.
  ReferralNote? get referral => _controller.referral;

  /// Questions still outstanding, derived from the loaded ruleset so the UI can
  /// never ask fewer than the engine needs (SI-3).
  List<String> get outstandingQuestions {
    final current = state;
    final draft = switch (current) {
      ManualFallback(:final draft) => draft,
      MandatoryQuestions(:final draft) => draft,
      VitalsCapture(:final draft) => draft,
      Confirmation(:final draft) => draft,
      ExtractedDraft(:final draft) => draft,
      NeedsMoreInfo(:final draft) => draft,
      _ => null,
    };
    if (draft == null) return const [];
    return draft.outstandingQuestions(requiredFields: ref.read(rulesetProvider).redRequiredFields);
  }

  void reset() {
    _controller.reset();
    state = _controller.state;
  }

  AssessmentState send(AssessmentEvent event) => state = _controller.dispatch(event);

  Future<AssessmentState> selectPatient(PatientRecord patient) async =>
      state = await _controller.selectPatient(patient);

  /// Records one answer. An "unknown" reply records nothing at all, so the
  /// field stays unanswered rather than becoming a silent "no" (SI-3).
  AssessmentState answer(String path, SourcedValue? value) {
    if (value == null) return state;
    return state = _controller.dispatch(AnswerQuestion(path: path, value: value));
  }

  AssessmentState markUnobtainable(String path) =>
      state = _controller.dispatch(MarkVitalUnobtainable(path));

  Future<AssessmentState> evaluate() async => state = await _controller.evaluate();

  Future<AssessmentState> escalateToRed({String? note}) async =>
      state = await _controller.escalateToRed(note: note);

  Future<AssessmentState> generateReferral() async => state = await _controller.generateReferral();

  Future<AssessmentState> confirmSaved() async => state = await _controller.confirmSaved();
}

/// Allocates the worker/device identity on first run and remembers it.
Future<WorkerIdentity> loadOrCreateIdentity(ClinicalStore store, {Uuid uuid = const Uuid()}) async {
  final existing = await store.syncState.read('worker_identity');
  if (existing != null) {
    final parts = existing.split('|');
    if (parts.length >= 4) {
      return WorkerIdentity(
        workerId: parts[0],
        workerName: parts[1],
        workerCode: parts[2],
        deviceId: parts[3],
        contact: parts.length > 4 && parts[4].isNotEmpty ? parts[4] : null,
      );
    }
  }

  final identity = WorkerIdentity(
    workerId: uuid.v4(),
    workerName: 'ASHA worker',
    workerCode: 'W-000',
    deviceId: uuid.v4(),
  );
  await store.syncState.write(
    'worker_identity',
    '${identity.workerId}|${identity.workerName}|${identity.workerCode}|${identity.deviceId}|',
  );
  return identity;
}
