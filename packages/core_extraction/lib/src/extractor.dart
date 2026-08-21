import 'dart:math' as math;

import 'extracted_field.dart';
import 'lexicon.dart';
import 'text_normaliser.dart';

/// §9.2 — deterministic, lexicon-driven concept extraction.
///
/// Pure: same transcript and lexicon in, same draft out. No network, no model,
/// no clock (§9.7).
class ClinicalExtractor {
  ClinicalExtractor(this.lexicon)
    : _phraseIndex = _buildIndex(lexicon),
      _negationTokens = lexicon.negations.map(TextNormaliser.normaliseWord).toSet(),
      _unitIndex = _buildUnitIndex(lexicon),
      _numberWords = {
        for (final entry in lexicon.numberWords.entries)
          TextNormaliser.normaliseWord(entry.key): entry.value,
      };

  static const version = '1.0.0';

  /// §9.4 — negation reaches at most this many tokens, or to the clause
  /// boundary, whichever is shorter.
  static const negationWindow = 6;

  /// §9.5 — a duration must sit within this many tokens of the concept.
  static const durationWindow = 5;

  static const maxNgram = 4;

  final Lexicon lexicon;
  final Map<String, List<LexiconConcept>> _phraseIndex;
  final Set<String> _negationTokens;
  final Map<String, DurationUnit> _unitIndex;
  final Map<String, int> _numberWords;

  ExtractionDraft extract(String transcript) {
    final tokens = TextNormaliser.tokenise(transcript);
    final matches = <_Match>[];

    // Sliding n-gram match, longest first so "ताप आहे" wins over "ताप".
    for (var size = maxNgram; size >= 1; size--) {
      for (var start = 0; start + size <= tokens.length; start++) {
        final window = tokens.sublist(start, start + size);
        if (window.any((token) => token.isClauseBreak)) continue;

        final key = window.map((token) => token.text).join(' ');
        final concepts = _phraseIndex[key];
        if (concepts == null) continue;

        for (final concept in concepts) {
          matches.add(_Match(
            concept: concept,
            tokenStart: start,
            tokenEnd: start + size - 1,
            charStart: window.first.start,
            charEnd: window.last.end,
          ));
        }
      }
    }

    final fields = <ExtractedField>[];
    for (final match in matches) {
      final negated = _isNegated(tokens, match);
      final duration = match.concept.type == ConceptType.booleanWithDuration && !negated
          ? _resolveDuration(tokens, match)
          : null;

      fields.add(ExtractedField(
        concept: match.concept.concept,
        fieldPath: match.concept.fieldPath,
        // §9.7 — presence only. Severity is never inferred from words.
        value: negated ? 'NO' : 'YES',
        sourcePhrase: transcript.substring(match.charStart, match.charEnd),
        start: match.charStart,
        end: match.charEnd,
        negated: negated,
        durationDays: duration,
        durationFieldPath: match.concept.durationFieldPath,
        noteKey: match.concept.noteKey,
      ));
    }

    return ExtractionDraft(
      fields: _deduplicate(fields),
      transcript: transcript,
      lexiconVersion: lexicon.version,
      extractorVersion: version,
    );
  }

  /// §9.4 — bidirectional negation.
  ///
  /// Indic languages are verb-final, so the negation usually *follows* the
  /// concept ("जुलाब नाही" = "no diarrhoea"). Searching only backwards, as an
  /// English-shaped implementation would, silently turns every Marathi denial
  /// into an affirmation — which is why the bidirectional window is a MUST.
  bool _isNegated(List<NormalisedToken> tokens, _Match match) {
    bool scan(int from, int to, int step) {
      var steps = 0;
      for (var index = from; step > 0 ? index <= to : index >= to; index += step) {
        if (index < 0 || index >= tokens.length) break;
        if (++steps > negationWindow) break;
        final token = tokens[index];
        // A clause boundary ends the negation's reach.
        if (token.isClauseBreak) break;
        if (_negationTokens.contains(token.text)) return true;
      }
      return false;
    }

    final forward = scan(match.tokenEnd + 1, tokens.length - 1, 1);
    final backward = scan(match.tokenStart - 1, 0, -1);
    return forward || backward;
  }

  /// §9.5 — nearest numeric+unit pair within [durationWindow] tokens.
  int? _resolveDuration(List<NormalisedToken> tokens, _Match match) {
    final lower = math.max(0, match.tokenStart - durationWindow);
    final upper = math.min(tokens.length - 1, match.tokenEnd + durationWindow);

    ({int value, DurationUnit unit})? best;
    int? bestDistance;

    for (var index = lower; index <= upper; index++) {
      final unit = _unitIndex[tokens[index].text];
      if (unit == null) continue;

      // The number is the nearest preceding numeric token.
      final number = _numberBefore(tokens, index, lower);
      if (number == null) continue;

      final distance = index < match.tokenStart
          ? match.tokenStart - index
          : index - match.tokenEnd;
      if (bestDistance == null || distance < bestDistance) {
        bestDistance = distance;
        best = (value: number, unit: unit);
      }
    }

    if (best == null) return null;

    final days = best.value * best.unit.daysPerUnit;
    // Hours round up, with a floor of one day: "since this morning" is a day.
    return math.max(1, days.ceil());
  }

  int? _numberBefore(List<NormalisedToken> tokens, int unitIndex, int lowerBound) {
    for (var index = unitIndex - 1; index >= lowerBound && index >= unitIndex - 3; index--) {
      final token = tokens[index].text;
      final digits = int.tryParse(token);
      if (digits != null) return digits;
      final word = _numberWords[token];
      if (word != null) return word;
    }
    return null;
  }

  /// §9.2 — one field per concept: longest span wins, and an explicit negation
  /// beats an affirmation of the same concept.
  List<ExtractedField> _deduplicate(List<ExtractedField> fields) {
    final byConcept = <String, ExtractedField>{};

    for (final field in fields) {
      final existing = byConcept[field.concept];
      if (existing == null) {
        byConcept[field.concept] = field;
        continue;
      }
      if (field.negated && !existing.negated) {
        byConcept[field.concept] = field;
        continue;
      }
      if (existing.negated && !field.negated) continue;
      if (field.spanLength > existing.spanLength) {
        byConcept[field.concept] = field;
        continue;
      }
      // Same span length: prefer the one that resolved a duration.
      if (field.spanLength == existing.spanLength &&
          field.durationDays != null &&
          existing.durationDays == null) {
        byConcept[field.concept] = field;
      }
    }

    final ordered = byConcept.values.toList()..sort((a, b) => a.start.compareTo(b.start));
    return List.unmodifiable(ordered);
  }

  static Map<String, List<LexiconConcept>> _buildIndex(Lexicon lexicon) {
    final index = <String, List<LexiconConcept>>{};
    for (final concept in lexicon.concepts) {
      for (final phrase in concept.allPhrases) {
        final key = TextNormaliser.tokenise(phrase).map((token) => token.text).join(' ');
        if (key.isEmpty) continue;
        (index[key] ??= []).add(concept);
      }
    }
    return index;
  }

  static Map<String, DurationUnit> _buildUnitIndex(Lexicon lexicon) {
    final index = <String, DurationUnit>{};
    for (final unit in lexicon.durationUnits) {
      for (final phrase in unit.allPhrases) {
        index[TextNormaliser.normaliseWord(phrase)] = unit;
      }
    }
    return index;
  }
}

class _Match {
  const _Match({
    required this.concept,
    required this.tokenStart,
    required this.tokenEnd,
    required this.charStart,
    required this.charEnd,
  });

  final LexiconConcept concept;
  final int tokenStart;
  final int tokenEnd;
  final int charStart;
  final int charEnd;
}
