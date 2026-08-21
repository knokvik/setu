/// Symptom extraction (architecture.md §9).
///
/// Deterministic and lexicon-driven: no ML runtime, no network. This is a
/// draft-filler, not a decision-maker — everything it produces is
/// EXTRACTED_UNCONFIRMED and invisible to the engine until a human confirms it
/// (SI-5).
library;

export 'src/extracted_field.dart';
export 'src/extractor.dart';
export 'src/lexicon.dart';
export 'src/text_normaliser.dart';
