typedef JsonMap = Map<String, dynamic>;

enum ClinicalSource {
  unset,
  extractedUnconfirmed,
  confirmedByWorker,
  guidedAnswer,
  measured,
  notAvailable,
}

extension ClinicalSourceX on ClinicalSource {
  String get wireName => switch (this) {
    ClinicalSource.unset => 'UNSET',
    ClinicalSource.extractedUnconfirmed => 'EXTRACTED_UNCONFIRMED',
    ClinicalSource.confirmedByWorker => 'CONFIRMED_BY_WORKER',
    ClinicalSource.guidedAnswer => 'GUIDED_ANSWER',
    ClinicalSource.measured => 'MEASURED',
    ClinicalSource.notAvailable => 'NOT_AVAILABLE',
  };

  bool get visibleToEngine => switch (this) {
    ClinicalSource.confirmedByWorker ||
    ClinicalSource.guidedAnswer ||
    ClinicalSource.measured ||
    ClinicalSource.notAvailable => true,
    ClinicalSource.unset || ClinicalSource.extractedUnconfirmed => false,
  };

  static ClinicalSource fromWire(Object? value) =>
      ClinicalSource.values.firstWhere(
        (source) => source.wireName == value,
        orElse: () => ClinicalSource.unset,
      );
}

class SourcedValue {
  const SourcedValue({required this.value, required this.source});

  final Object? value;
  final ClinicalSource source;

  bool get isUnknown => !source.visibleToEngine || value == null;
  bool get isUnobtainable => source == ClinicalSource.notAvailable;
  bool get isKnown =>
      source.visibleToEngine && !isUnobtainable && value != null;

  Object? get projectedValue {
    if (isUnobtainable) return const UnobtainableValue();
    if (isUnknown) return const UnknownValue();
    return value;
  }

  JsonMap toJson() => {'value': value, 'source': source.wireName};

  factory SourcedValue.fromJson(Object? raw) {
    if (raw is Map<String, dynamic>) {
      return SourcedValue(
        value: raw['value'],
        source: ClinicalSourceX.fromWire(raw['source']),
      );
    }
    return SourcedValue(value: raw, source: ClinicalSource.unset);
  }
}

/// Private sentinels let the interpreter distinguish unknown from unobtainable
/// without putting magic strings into the clinical payload.
class UnknownValue {
  const UnknownValue();
}

class UnobtainableValue {
  const UnobtainableValue();
}

enum PatientSex { male, female, other, unknown }

extension PatientSexX on PatientSex {
  String get wireName => switch (this) {
    PatientSex.male => 'M',
    PatientSex.female => 'F',
    PatientSex.other => 'OTHER',
    PatientSex.unknown => 'UNKNOWN',
  };

  static PatientSex fromWire(Object? value) => switch (value) {
    'M' || 'MALE' => PatientSex.male,
    'F' || 'FEMALE' => PatientSex.female,
    'OTHER' => PatientSex.other,
    _ => PatientSex.unknown,
  };
}

class WorkerOverride {
  const WorkerOverride({this.escalateToRed = false, this.note});

  final bool escalateToRed;
  final String? note;
}

/// Canonical, flattened representation consumed by the pure engine.
/// Field names intentionally match the JSON paths in the ruleset.
class ClinicalAssessment {
  ClinicalAssessment({
    required this.ageMonths,
    this.sex = PatientSex.unknown,
    Map<String, SourcedValue>? fields,
    this.workerOverride = const WorkerOverride(),
    this.previousBand,
    this.symptomsImproved,
  }) : fields = Map.unmodifiable(fields ?? const {});

  final int ageMonths;
  final PatientSex sex;
  final Map<String, SourcedValue> fields;
  final WorkerOverride workerOverride;
  final String? previousBand;
  final bool? symptomsImproved;

  SourcedValue valueAt(String path) {
    if (path == 'patient.age_months')
      return SourcedValue(value: ageMonths, source: ClinicalSource.measured);
    if (path == 'patient.sex')
      return SourcedValue(
        value: sex.wireName,
        source: ClinicalSource.confirmedByWorker,
      );
    if (path == 'worker_override.escalate_to_red')
      return SourcedValue(
        value: workerOverride.escalateToRed ? 'YES' : 'NO',
        source: ClinicalSource.guidedAnswer,
      );
    return fields[path] ??
        const SourcedValue(value: null, source: ClinicalSource.unset);
  }

  ClinicalAssessment copyWith({
    Map<String, SourcedValue>? fields,
    WorkerOverride? workerOverride,
    String? previousBand,
    bool? symptomsImproved,
  }) => ClinicalAssessment(
    ageMonths: ageMonths,
    sex: sex,
    fields: fields ?? this.fields,
    workerOverride: workerOverride ?? this.workerOverride,
    previousBand: previousBand ?? this.previousBand,
    symptomsImproved: symptomsImproved ?? this.symptomsImproved,
  );

  JsonMap toJson() => {
    'patient': {'age_months': ageMonths, 'sex': sex.wireName},
    'fields': {
      for (final entry in fields.entries) entry.key: entry.value.toJson(),
    },
    'worker_override': {
      'escalate_to_red': workerOverride.escalateToRed,
      'note': workerOverride.note,
    },
    'previous_band': previousBand,
    'symptoms_improved': symptomsImproved,
  };

  factory ClinicalAssessment.fromJson(JsonMap json) {
    final patient =
        (json['patient'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final rawFields =
        (json['fields'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final override =
        (json['worker_override'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    return ClinicalAssessment(
      ageMonths: (patient['age_months'] as num?)?.toInt() ?? -1,
      sex: PatientSexX.fromWire(patient['sex']),
      fields: {
        for (final entry in rawFields.entries)
          entry.key: SourcedValue.fromJson(entry.value),
      },
      workerOverride: WorkerOverride(
        escalateToRed:
            override['escalate_to_red'] == true ||
            override['escalate_to_red'] == 'YES',
        note: override['note'] as String?,
      ),
      previousBand: json['previous_band'] as String?,
      symptomsImproved: json['symptoms_improved'] as bool?,
    );
  }
}

enum TriageBand { red, yellow, green, needsMoreInfo, outOfScope }

extension TriageBandX on TriageBand {
  String get wireName => switch (this) {
    TriageBand.red => 'RED',
    TriageBand.yellow => 'YELLOW',
    TriageBand.green => 'GREEN',
    TriageBand.needsMoreInfo => 'NEEDS_MORE_INFO',
    TriageBand.outOfScope => 'OUT_OF_SCOPE',
  };

  int get rank => switch (this) {
    TriageBand.red => 3,
    TriageBand.yellow => 2,
    TriageBand.green => 1,
    TriageBand.needsMoreInfo => 0,
    TriageBand.outOfScope => 4,
  };
}

enum RuleSeverity { red, yellow, green }

extension RuleSeverityX on RuleSeverity {
  String get wireName => name.toUpperCase();
  int get rank => switch (this) {
    RuleSeverity.red => 3,
    RuleSeverity.yellow => 2,
    RuleSeverity.green => 1,
  };
  static RuleSeverity fromWire(Object? value) => RuleSeverity.values.firstWhere(
    (item) => item.wireName == value,
    orElse: () => RuleSeverity.green,
  );
}

class FiredRule {
  const FiredRule({
    required this.ruleId,
    required this.severity,
    required this.category,
    required this.reasonKey,
    required this.reasonText,
    required this.evidence,
    this.sourceRef,
  });

  final String ruleId;
  final RuleSeverity severity;
  final String category;
  final String reasonKey;
  final String reasonText;
  final Map<String, Object?> evidence;
  final String? sourceRef;

  JsonMap toJson() => {
    'rule_id': ruleId,
    'severity': severity.wireName,
    'category': category,
    'reason_key': reasonKey,
    'reason_text': reasonText,
    'evidence': evidence,
    'source_ref': sourceRef,
  };
}

class ClinicalTriageResult {
  const ClinicalTriageResult({
    required this.band,
    required this.firedRules,
    required this.blockingQuestions,
    required this.flooredBy,
    required this.escalatedByWorker,
    required this.adviceKey,
    required this.rulesetVersion,
    required this.engineVersion,
  });

  final TriageBand band;
  final List<FiredRule> firedRules;
  final List<String> blockingQuestions;
  final List<String> flooredBy;
  final bool escalatedByWorker;
  final String adviceKey;
  final String rulesetVersion;
  final String engineVersion;

  bool get hasExplanation =>
      firedRules.isNotEmpty &&
      firedRules.every((rule) => rule.reasonText.trim().isNotEmpty);
  String get reason => firedRules.map((rule) => rule.reasonText).join(' ');

  JsonMap toJson() => {
    'band': band.wireName,
    'fired_rules': firedRules
        .map((rule) => rule.toJson())
        .toList(growable: false),
    'blocking_questions': blockingQuestions,
    'floored_by': flooredBy,
    'escalated_by_worker': escalatedByWorker,
    'advice_key': adviceKey,
    'ruleset_version': rulesetVersion,
    'engine_version': engineVersion,
  };
}
