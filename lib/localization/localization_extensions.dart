import 'package:core_triage/core_triage.dart';

import '../features/triage/domain/models.dart';
import '../l10n/app_localizations.dart';

extension AppLocalizationsContext on AppLocalizations {
  String sexLabel(Sex sex) => switch (sex) {
    Sex.female => sexFemale,
    Sex.male => sexMale,
    Sex.unknown => sexUnknown,
  };

  /// Canonical model sex, used everywhere the new store is read.
  String patientSexLabel(PatientSex sex) => switch (sex) {
    PatientSex.female => sexFemale,
    PatientSex.male => sexMale,
    PatientSex.other || PatientSex.unknown => sexUnknown,
  };

  String answerLabel(Answer answer) => switch (answer) {
    Answer.yes => answerYes,
    Answer.no => answerNo,
    Answer.unknown => answerUnknown,
  };

  String triageFlagLabel(TriageFlag flag) => switch (flag) {
    TriageFlag.red => flagRed,
    TriageFlag.yellow => flagYellow,
    TriageFlag.green => flagGreen,
    TriageFlag.needsMoreInfo => flagNeedsMoreInfo,
    TriageFlag.outOfScope => flagOutOfScope,
  };

  /// Band label for results coming from the engine. Kept alongside
  /// [triageFlagLabel] so both paths render the same words.
  String bandLabel(TriageBand band) => switch (band) {
    TriageBand.red => flagRed,
    TriageBand.yellow => flagYellow,
    TriageBand.green => flagGreen,
    TriageBand.needsMoreInfo => flagNeedsMoreInfo,
    TriageBand.outOfScope => flagOutOfScope,
  };
}
