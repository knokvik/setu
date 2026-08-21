import 'package:core_model/core_model.dart';

class LexiconParseException implements Exception {
  const LexiconParseException(this.message);
  final String message;
  @override
  String toString() => 'LexiconParseException: $message';
}

enum ConceptType { boolean, booleanWithDuration }

extension ConceptTypeX on ConceptType {
  String get wireName => this == ConceptType.boolean ? 'BOOLEAN' : 'BOOLEAN_WITH_DURATION';
  static ConceptType fromWire(Object? value) =>
      value == 'BOOLEAN_WITH_DURATION' ? ConceptType.booleanWithDuration : ConceptType.boolean;
}

class LexiconConcept {
  const LexiconConcept({
    required this.concept,
    required this.fieldPath,
    required this.type,
    required this.phrases,
    this.durationFieldPath,
    this.noteKey,
  });

  final String concept;
  final String fieldPath;
  final ConceptType type;

  /// Language code -> phrases. §8.4: matching is language-agnostic, so a
  /// code-mixed sentence hits whichever entries it contains.
  final Map<String, List<String>> phrases;
  final String? durationFieldPath;
  final String? noteKey;

  Iterable<String> get allPhrases => phrases.values.expand((list) => list);

  factory LexiconConcept.fromJson(JsonMap json) {
    if (json['concept'] is! String || json['field_path'] is! String) {
      throw const LexiconParseException('concept requires `concept` and `field_path`');
    }
    final rawPhrases = (json['phrases'] as Map?)?.cast<String, dynamic>() ?? const {};
    return LexiconConcept(
      concept: json['concept'] as String,
      fieldPath: json['field_path'] as String,
      type: ConceptTypeX.fromWire(json['type']),
      durationFieldPath: json['duration_field_path'] as String?,
      noteKey: json['note_key'] as String?,
      phrases: {
        for (final entry in rawPhrases.entries)
          entry.key: (entry.value as List).cast<String>(),
      },
    );
  }
}

class DurationUnit {
  const DurationUnit({required this.name, required this.phrases, required this.daysPerUnit});

  final String name;
  final Map<String, List<String>> phrases;
  final double daysPerUnit;

  Iterable<String> get allPhrases => phrases.values.expand((list) => list);
}

class Lexicon {
  Lexicon({
    required this.version,
    required this.concepts,
    required this.negations,
    required this.durationUnits,
    required this.numberWords,
  });

  final String version;
  final List<LexiconConcept> concepts;

  /// Flattened across languages — §8.4 forbids per-word language routing.
  final Set<String> negations;
  final List<DurationUnit> durationUnits;
  final Map<String, int> numberWords;

  /// §9.3 — observation fields that require looking at the child. These are
  /// guided-question-only and MUST NOT be extractable from speech, because a
  /// caregiver saying "her eyes look sunken" is not the worker observing it.
  static const observationOnlyFields = <String>{
    'observations.sunken_eyes',
    'observations.skin_pinch',
    'observations.drinking_pattern',
    'observations.chest_indrawing',
    'observations.stridor_when_calm',
    'observations.grunting',
    'observations.nasal_flaring',
    'observations.oedema_both_feet',
    'observations.visible_severe_wasting',
    'observations.stiff_neck',
    'observations.restless_irritable',
    'observations.severe_respiratory_distress',
  };

  factory Lexicon.fromJson(JsonMap json) {
    if (json['concepts'] is! List) {
      throw const LexiconParseException('lexicon requires a `concepts` list');
    }

    final concepts = (json['concepts'] as List)
        .map((raw) => LexiconConcept.fromJson((raw as Map).cast<String, dynamic>()))
        .toList(growable: false);

    for (final concept in concepts) {
      if (observationOnlyFields.contains(concept.fieldPath)) {
        throw LexiconParseException(
          '${concept.fieldPath} is observation-only and must not be extracted from speech (§9.3)',
        );
      }
    }

    final negationsRaw = (json['negations'] as Map?)?.cast<String, dynamic>() ?? const {};
    final unitsRaw = (json['duration_units'] as Map?)?.cast<String, dynamic>() ?? const {};
    final numbersRaw = (json['number_words'] as Map?)?.cast<String, dynamic>() ?? const {};

    const daysPer = {'hours': 1 / 24, 'days': 1.0, 'weeks': 7.0, 'months': 30.0};

    return Lexicon(
      version: json['lexicon_version'] as String? ?? 'unknown',
      concepts: concepts,
      negations: {
        for (final entry in negationsRaw.entries) ...(entry.value as List).cast<String>(),
      },
      durationUnits: [
        for (final entry in unitsRaw.entries)
          DurationUnit(
            name: entry.key,
            daysPerUnit: daysPer[entry.key] ?? 1.0,
            phrases: {
              for (final language in (entry.value as Map).cast<String, dynamic>().entries)
                language.key: (language.value as List).cast<String>(),
            },
          ),
      ],
      numberWords: {
        for (final language in numbersRaw.entries)
          for (final word in (language.value as Map).cast<String, dynamic>().entries)
            word.key: (word.value as num).toInt(),
      },
    );
  }
}
