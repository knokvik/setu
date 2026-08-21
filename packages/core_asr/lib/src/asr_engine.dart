import 'asr_result.dart';

/// §8.2 — the contract every speech engine implements.
///
/// Deliberately narrow. Anything the clinical path needs from speech is a
/// transcript plus a confidence; nothing about beam widths or tensors leaks
/// past this line.
abstract interface class AsrEngine {
  String get modelVersion;

  Set<String> get supportedLanguages;

  /// [pcm] is 16-bit signed mono at [sampleRate].
  Future<AsrResult> transcribe({
    required List<int> pcm,
    required int sampleRate,
    required String language,
  });
}

/// §8.2 implementation 3 — always unavailable.
///
/// Not a placeholder: this is a shipped implementation whose job is to prove
/// the manual path never depends on speech. Wiring the app to it must still
/// produce a complete assessment.
class NullAsrEngine implements AsrEngine {
  const NullAsrEngine();

  @override
  String get modelVersion => 'none';

  @override
  Set<String> get supportedLanguages => const {};

  @override
  Future<AsrResult> transcribe({
    required List<int> pcm,
    required int sampleRate,
    required String language,
  }) async => AsrResult.failed(error: AsrError.unavailable, languageDetected: language);
}
