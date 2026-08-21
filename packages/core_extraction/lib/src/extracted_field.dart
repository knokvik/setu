import 'package:core_model/core_model.dart';

/// One value the extractor drafted, with the span that produced it so the
/// confirmation screen can highlight it in the transcript (§9.6).
class ExtractedField {
  const ExtractedField({
    required this.concept,
    required this.fieldPath,
    required this.value,
    required this.sourcePhrase,
    required this.start,
    required this.end,
    this.negated = false,
    this.durationDays,
    this.durationFieldPath,
    this.noteKey,
  });

  final String concept;
  final String fieldPath;

  /// 'YES' or 'NO'. §9.7 forbids inferring severity, so this is only ever a
  /// presence value.
  final String value;

  /// Exact substring of the original transcript.
  final String sourcePhrase;
  final int start;
  final int end;
  final bool negated;
  final int? durationDays;
  final String? durationFieldPath;
  final String? noteKey;

  int get spanLength => end - start;

  /// SI-5 — everything the extractor produces is a draft.
  SourcedValue toSourcedValue() => SourcedValue(value: value, source: ClinicalSource.extractedUnconfirmed);

  /// Flattens into the field map the draft consumes, including the duration
  /// companion field when one was resolved.
  Map<String, SourcedValue> toFields() => {
    fieldPath: toSourcedValue(),
    if (durationDays != null && durationFieldPath != null)
      durationFieldPath!: SourcedValue(
        value: durationDays,
        source: ClinicalSource.extractedUnconfirmed,
      ),
  };

  JsonMap toJson() => {
    'concept': concept,
    'field_path': fieldPath,
    'value': value,
    'source_phrase': sourcePhrase,
    'start': start,
    'end': end,
    'negated': negated,
    'duration_days': durationDays,
    'note_key': noteKey,
  };
}

class ExtractionDraft {
  const ExtractionDraft({
    required this.fields,
    required this.transcript,
    required this.lexiconVersion,
    this.extractorVersion = '1.0.0',
  });

  final List<ExtractedField> fields;
  final String transcript;
  final String lexiconVersion;
  final String extractorVersion;

  bool get isEmpty => fields.isEmpty;

  ExtractedField? forConcept(String concept) {
    for (final field in fields) {
      if (field.concept == concept) return field;
    }
    return null;
  }

  /// The map handed to `AssessmentDraft.withExtraction`.
  Map<String, SourcedValue> toFieldMap() => {
    for (final field in fields) ...field.toFields(),
  };

  JsonMap toJson() => {
    'transcript': transcript,
    'lexicon_version': lexiconVersion,
    'extractor_version': extractorVersion,
    'fields': fields.map((field) => field.toJson()).toList(growable: false),
  };
}
