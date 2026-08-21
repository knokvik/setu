import '../l10n/app_localizations.dart';
import '../features/triage/domain/models.dart';

extension AppLocalizationsContext on AppLocalizations {
  String sexLabel(Sex sex) => switch (sex) {
    Sex.female => sexFemale,
    Sex.male => sexMale,
    Sex.unknown => sexUnknown,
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
}
