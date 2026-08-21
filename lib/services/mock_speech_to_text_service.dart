import 'asr_service.dart';

/// Deterministic ASR for tests, demos, and any build without a model pack.
///
/// It returns clinically plausible Hindi/Marathi utterances so the extraction
/// and human-gate screens can be exercised end to end, and so the demo flow
/// works on a device that has never downloaded 700 MB of ONNX.
class MockSpeechToTextService implements AsrService {
  const MockSpeechToTextService({
    this.latency = const Duration(milliseconds: 350),
    this.confidence = 0.82,
    this.forcedError,
  });

  /// Simulated inference cost, so loading states are visible in the demo.
  final Duration latency;

  final double confidence;

  /// When set, every call fails with this code. Used by tests that assert the
  /// manual-entry fallback, which is the behaviour that actually matters.
  final AsrErrorCode? forcedError;

  static const _transcripts = <String, String>{
    'hi': 'बच्चे को बुखार है और सांस तेज चल रही है',
    'mr': 'मुलाला ताप आहे आणि श्वास जलद चालू आहे',
    'en': 'The child has fever and is breathing fast',
  };

  @override
  Future<AsrResult> transcribe(String audioPath, {required String language}) async {
    await Future<void>.delayed(latency);
    final resolved = normaliseAsrLanguage(language);
    if (forcedError != null) {
      return AsrResult.failure(
        error: forcedError!,
        language: resolved,
        durationMs: latency.inMilliseconds,
        modelVersion: 'mock-1.0.0',
      );
    }
    return AsrResult(
      text: _transcripts[resolved] ?? _transcripts['hi']!,
      confidence: confidence,
      language: resolved,
      durationMs: latency.inMilliseconds,
      modelVersion: 'mock-1.0.0',
    );
  }
}
