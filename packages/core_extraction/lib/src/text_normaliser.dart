/// §9.2 normalisation.
///
/// Everything here is reversible in the sense that matters: token offsets are
/// preserved, so the confirmation screen can still highlight the exact phrase
/// in the *original* transcript that produced a value (§9.6).
class NormalisedToken {
  const NormalisedToken({
    required this.text,
    required this.start,
    required this.end,
    this.isClauseBreak = false,
  });

  /// Normalised form used for matching.
  final String text;

  /// Offsets into the ORIGINAL transcript, for highlighting.
  final int start;
  final int end;

  /// True for `,` `।` `.` and the conjunctions listed in §9.4, which close a
  /// negation clause.
  final bool isClauseBreak;

  @override
  String toString() => '$text[$start:$end]';
}

abstract final class TextNormaliser {
  /// Devanagari digits map onto ASCII so "३ दिवस" and "3 दिवस" behave alike.
  static const _digitMap = {
    '०': '0', '१': '1', '२': '2', '३': '3', '४': '4',
    '५': '5', '६': '6', '७': '7', '८': '8', '९': '9',
  };

  /// §9.4 — tokens that close a clause for negation scoping.
  static const clauseBreakWords = {'और', 'आणि', 'and', 'लेकिन', 'पण', 'but'};
  static const clauseBreakPunctuation = {',', '।', '.', ';', '?', '!', '|'};

  static String normaliseWord(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final mapped = _digitMap[char];
      if (mapped != null) {
        buffer.write(mapped);
        continue;
      }
      // Strip punctuation but keep digits, letters and combining marks so
      // Devanagari matras survive.
      if (clauseBreakPunctuation.contains(char)) continue;
      if (RegExp(r'''[\-–—"'()\[\]{}:*_/\\]''').hasMatch(char)) continue;
      buffer.write(char);
    }
    return buffer.toString().toLowerCase().trim();
  }

  /// Tokenises while remembering where each token came from.
  static List<NormalisedToken> tokenise(String transcript) {
    final tokens = <NormalisedToken>[];
    final pattern = RegExp(r'\S+');

    for (final match in pattern.allMatches(transcript)) {
      final raw = match.group(0)!;

      // A token like "नाही," carries both a word and a clause break.
      final trailingBreak = raw.isNotEmpty && clauseBreakPunctuation.contains(raw[raw.length - 1]);
      final word = normaliseWord(raw);

      if (word.isNotEmpty) {
        tokens.add(NormalisedToken(
          text: word,
          start: match.start,
          end: match.end,
          isClauseBreak: clauseBreakWords.contains(word),
        ));
      }
      if (trailingBreak) {
        tokens.add(NormalisedToken(
          text: raw[raw.length - 1],
          start: match.end - 1,
          end: match.end,
          isClauseBreak: true,
        ));
      }
    }
    return tokens;
  }
}
