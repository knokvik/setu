import 'asr_engine.dart';
import 'asr_result.dart';

/// §8.2 implementation 2 — fixture-driven.
///
/// Used by tests and by the `demoSafe` build flavour (phases.md 8.6), so a
/// demo never depends on a microphone, a quiet room, or a model that loads.
class FakeAsrEngine implements AsrEngine {
  FakeAsrEngine({
    this.fixtures = const {},
    this.defaultResult,
    this.latency = Duration.zero,
    this.modelVersion = 'fake-1.0.0',
    Set<String>? supportedLanguages,
  }) : supportedLanguages = supportedLanguages ?? const {'hi', 'mr', 'en'};

  /// Keyed by language, so one engine can serve a multilingual rehearsal.
  final Map<String, AsrResult> fixtures;
  final AsrResult? defaultResult;
  final Duration latency;

  @override
  final String modelVersion;

  @override
  final Set<String> supportedLanguages;

  /// Every call made, for tests that assert the audio never left the device.
  final List<({int samples, int sampleRate, String language})> calls = [];

  @override
  Future<AsrResult> transcribe({
    required List<int> pcm,
    required int sampleRate,
    required String language,
  }) async {
    calls.add((samples: pcm.length, sampleRate: sampleRate, language: language));
    if (latency > Duration.zero) await Future<void>.delayed(latency);

    if (!supportedLanguages.contains(_base(language))) {
      return AsrResult.failed(
        error: AsrError.unsupportedLanguage,
        languageDetected: language,
        modelVersion: modelVersion,
      );
    }
    if (pcm.isEmpty) {
      return AsrResult.failed(
        error: AsrError.noSpeechDetected,
        languageDetected: language,
        modelVersion: modelVersion,
      );
    }

    final fixture = fixtures[_base(language)] ?? fixtures[language] ?? defaultResult;
    if (fixture == null) {
      return AsrResult.failed(
        error: AsrError.inferenceFailed,
        languageDetected: language,
        modelVersion: modelVersion,
      );
    }
    return AsrResult(
      text: fixture.text,
      confidence: fixture.confidence,
      languageDetected: fixture.languageDetected.isEmpty ? language : fixture.languageDetected,
      durationMs: fixture.durationMs,
      engineError: fixture.engineError,
      modelVersion: modelVersion,
    );
  }

  static String _base(String language) => language.split(RegExp('[-_]')).first.toLowerCase();
}
