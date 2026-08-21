import 'dart:convert';

enum Sex {
  female('female', 'Girl / मुलगी'),
  male('male', 'Boy / मुलगा'),
  unknown('unknown', 'Unknown / माहीत नाही');

  const Sex(this.code, this.label);
  final String code;
  final String label;

  static Sex fromCode(String? code) => Sex.values.firstWhere(
    (value) => value.code == code,
    orElse: () => Sex.unknown,
  );
}

enum Answer { yes, no, unknown }

extension AnswerX on Answer {
  String get code => name;
  String get label => switch (this) {
    Answer.yes => 'Yes / होय',
    Answer.no => 'No / नाही',
    Answer.unknown => 'Unknown / माहीत नाही',
  };
}

enum TriageFlag { red, yellow, green, needsMoreInfo, outOfScope }

extension TriageFlagX on TriageFlag {
  String get code => switch (this) {
    TriageFlag.red => 'red',
    TriageFlag.yellow => 'yellow',
    TriageFlag.green => 'green',
    TriageFlag.needsMoreInfo => 'needs_more_info',
    TriageFlag.outOfScope => 'out_of_scope',
  };
  String get label => switch (this) {
    TriageFlag.red => 'RED / तातडीने रेफर',
    TriageFlag.yellow => 'YELLOW / लवकर PHC',
    TriageFlag.green => 'GREEN / नियमित काळजी',
    TriageFlag.needsMoreInfo => 'CHECK / माहिती अपूर्ण',
    TriageFlag.outOfScope => 'CHECK / PHC सल्ला',
  };
}

class Patient {
  const Patient({
    required this.id,
    required this.name,
    required this.ageMonths,
    required this.sex,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int ageMonths;
  final Sex sex;
  final DateTime createdAt;
}

class SymptomChecklist {
  const SymptomChecklist({
    this.unableToDrink = Answer.unknown,
    this.vomitsEverything = Answer.unknown,
    this.convulsions = Answer.unknown,
    this.convulsingNow = Answer.unknown,
    this.lethargic = Answer.unknown,
    this.chestIndrawing = Answer.unknown,
    this.stridorWhenCalm = Answer.unknown,
    this.diarrhoea = Answer.unknown,
    this.fever = Answer.unknown,
  });

  final Answer unableToDrink;
  final Answer vomitsEverything;
  final Answer convulsions;
  final Answer convulsingNow;
  final Answer lethargic;
  final Answer chestIndrawing;
  final Answer stridorWhenCalm;
  final Answer diarrhoea;
  final Answer fever;

  SymptomChecklist copyWith({
    Answer? unableToDrink,
    Answer? vomitsEverything,
    Answer? convulsions,
    Answer? convulsingNow,
    Answer? lethargic,
    Answer? chestIndrawing,
    Answer? stridorWhenCalm,
    Answer? diarrhoea,
    Answer? fever,
  }) => SymptomChecklist(
    unableToDrink: unableToDrink ?? this.unableToDrink,
    vomitsEverything: vomitsEverything ?? this.vomitsEverything,
    convulsions: convulsions ?? this.convulsions,
    convulsingNow: convulsingNow ?? this.convulsingNow,
    lethargic: lethargic ?? this.lethargic,
    chestIndrawing: chestIndrawing ?? this.chestIndrawing,
    stridorWhenCalm: stridorWhenCalm ?? this.stridorWhenCalm,
    diarrhoea: diarrhoea ?? this.diarrhoea,
    fever: fever ?? this.fever,
  );

  Map<String, Object?> toJson() => {
    'unable_to_drink': unableToDrink.code,
    'vomits_everything': vomitsEverything.code,
    'convulsions': convulsions.code,
    'convulsing_now': convulsingNow.code,
    'lethargic': lethargic.code,
    'chest_indrawing': chestIndrawing.code,
    'stridor_when_calm': stridorWhenCalm.code,
    'diarrhoea': diarrhoea.code,
    'fever': fever.code,
  };
}

class Vitals {
  const Vitals({this.temperature, this.respiratoryRate, this.muac});

  final double? temperature;
  final int? respiratoryRate;
  final double? muac;

  Vitals copyWith({double? temperature, int? respiratoryRate, double? muac}) =>
      Vitals(
        temperature: temperature ?? this.temperature,
        respiratoryRate: respiratoryRate ?? this.respiratoryRate,
        muac: muac ?? this.muac,
      );

  Map<String, Object?> toJson() => {
    'temperature': temperature,
    'respiratory_rate': respiratoryRate,
    'muac_cm': muac,
  };
}

class TriageResult {
  const TriageResult({
    required this.flag,
    required this.reason,
    required this.referralNote,
    required this.confidence,
    required this.firedRuleIds,
    this.blockingQuestions = const [],
  });

  final TriageFlag flag;
  final String reason;
  final String referralNote;
  final double confidence;
  final List<String> firedRuleIds;
  final List<String> blockingQuestions;

  Map<String, Object?> toJson() => {
    'flag': flag.code,
    'reason': reason,
    'referral_note': referralNote,
    'confidence': confidence,
    'fired_rule_ids': firedRuleIds,
    'blocking_questions': blockingQuestions,
  };

  factory TriageResult.fromJson(Map<String, dynamic> json) => TriageResult(
    flag: TriageFlag.values.firstWhere(
      (item) => item.code == json['flag'],
      orElse: () => TriageFlag.yellow,
    ),
    reason: json['reason'] as String? ?? '',
    referralNote: json['referral_note'] as String? ?? '',
    confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
    firedRuleIds: (json['fired_rule_ids'] as List<dynamic>? ?? const [])
        .cast<String>(),
    blockingQuestions:
        (json['blocking_questions'] as List<dynamic>? ?? const [])
            .cast<String>(),
  );
}

class Visit {
  const Visit({
    required this.id,
    required this.patient,
    required this.createdAt,
    required this.symptoms,
    required this.vitals,
    required this.freeTextSymptoms,
    this.result,
  });

  final String id;
  final Patient patient;
  final DateTime createdAt;
  final SymptomChecklist symptoms;
  final Vitals vitals;
  final String freeTextSymptoms;
  final TriageResult? result;
}

class TriageDraft {
  const TriageDraft({
    this.patient,
    this.symptoms = const SymptomChecklist(),
    this.vitals = const Vitals(),
    this.freeTextSymptoms = '',
    this.audioPath,
    this.transcript = '',
    this.result,
  });

  final Patient? patient;
  final SymptomChecklist symptoms;
  final Vitals vitals;
  final String freeTextSymptoms;
  final String? audioPath;
  final String transcript;
  final TriageResult? result;

  TriageDraft copyWith({
    Patient? patient,
    SymptomChecklist? symptoms,
    Vitals? vitals,
    String? freeTextSymptoms,
    String? audioPath,
    String? transcript,
    TriageResult? result,
  }) => TriageDraft(
    patient: patient ?? this.patient,
    symptoms: symptoms ?? this.symptoms,
    vitals: vitals ?? this.vitals,
    freeTextSymptoms: freeTextSymptoms ?? this.freeTextSymptoms,
    audioPath: audioPath ?? this.audioPath,
    transcript: transcript ?? this.transcript,
    result: result ?? this.result,
  );

  Map<String, Object?> toClinicalJson() => {
    'age_months': patient?.ageMonths,
    'sex': patient?.sex.code,
    'temperature': vitals.temperature,
    'respiratory_rate': vitals.respiratoryRate,
    'muac_cm': vitals.muac,
    'unable_to_drink': symptoms.unableToDrink == Answer.yes,
    'vomits_everything': symptoms.vomitsEverything == Answer.yes,
    'convulsions': symptoms.convulsions == Answer.yes,
    'convulsing_now': symptoms.convulsingNow == Answer.yes,
    'lethargic': symptoms.lethargic == Answer.yes,
    'chest_indrawing': symptoms.chestIndrawing == Answer.yes,
    'stridor_when_calm': symptoms.stridorWhenCalm == Answer.yes,
    'diarrhoea': symptoms.diarrhoea == Answer.yes,
    'free_text_symptoms': freeTextSymptoms,
  };

  String toJson() => jsonEncode(toClinicalJson());
}
