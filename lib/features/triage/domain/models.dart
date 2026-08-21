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

/// Display-only enums retained for existing surfaces.
///
/// The clinical draft types that used to live here were removed: they mapped an
/// UNKNOWN answer to `false` when serialising, which turns "nobody asked" into
/// "the answer is no" — exactly the silent de-escalation SI-3 forbids. Clinical
/// state now lives in `AssessmentDraft` and `ClinicalAssessmentDocument`, where
/// every value carries its provenance.
