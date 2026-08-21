/// ASR abstraction (architecture.md §8).
///
/// The interface lives in a pure package so the clinical path can be tested,
/// and demoed, without a model on the device. `NullAsrEngine` exists precisely
/// to prove the manual fallback works (SI-8, Phase 3 DoD).
library;

export 'src/asr_engine.dart';
export 'src/asr_result.dart';
export 'src/confidence_policy.dart';
export 'src/fake_asr_engine.dart';
