import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:core_triage/core_triage.dart';

import '../../../localization/locale_provider.dart';
import '../domain/models.dart';
import '../domain/triage_engine.dart';
import '../data/local/app_database.dart' show AppDatabase;
import '../data/repositories/triage_repository.dart';
import '../data/services/audio_recorder_service.dart';
import '../data/services/permission_service.dart';
import '../data/services/speech_to_text_service.dart';
import '../data/services/ruleset_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final triageRepositoryProvider = Provider<TriageRepository>(
  (ref) => TriageRepository(ref.watch(databaseProvider)),
);
final ruleSetProvider = FutureProvider<RuleSet>(
  (ref) => const BundledRuleSetService().load(),
);
final decisionModelProvider = FutureProvider<ClinicalDecisionModel>(
  (ref) async => RuleBasedClinicalDecisionModel(
    await ref.watch(ruleSetProvider.future),
    locale: ref.watch(localeProvider).languageCode,
  ),
);
final speechToTextProvider = Provider<SpeechToTextService>(
  (ref) => const MockSpeechToTextService(),
);
final permissionServiceProvider = Provider<PermissionService>(
  (ref) => PermissionService(),
);
final audioRecorderProvider = Provider<AudioRecorderService>((ref) {
  final service = AudioRecorderService();
  ref.onDispose(service.dispose);
  return service;
});

final patientsProvider = StreamProvider<List<Patient>>(
  (ref) => ref.watch(triageRepositoryProvider).watchPatients(),
);
final visitsProvider = StreamProvider<List<Visit>>(
  (ref) => ref.watch(triageRepositoryProvider).watchVisits(),
);

class DraftNotifier extends Notifier<TriageDraft> {
  @override
  TriageDraft build() => const TriageDraft();

  void reset() => state = const TriageDraft();
  void setPatient(Patient patient) => state = state.copyWith(patient: patient);
  void setSymptoms(SymptomChecklist symptoms) =>
      state = state.copyWith(symptoms: symptoms);
  void setVitals(Vitals vitals) => state = state.copyWith(vitals: vitals);
  void setFreeText(String text) =>
      state = state.copyWith(freeTextSymptoms: text);
  void setAudio({String? path, String? transcript}) => state = state.copyWith(
    audioPath: path,
    transcript: transcript ?? state.transcript,
  );
  void setResult(TriageResult result) => state = state.copyWith(result: result);
}

final draftProvider = NotifierProvider<DraftNotifier, TriageDraft>(
  DraftNotifier.new,
);
