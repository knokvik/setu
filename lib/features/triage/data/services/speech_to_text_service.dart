import 'package:core_asr/core_asr.dart' show AsrError;

import '../../../../services/asr_service.dart';

/// A draft returned by ASR. Only the Human Gate may turn extracted values into
/// confirmed clinical fields.
class SpeechTranscription {
  const SpeechTranscription({
    required this.text,
    required this.confidence,
    required this.language,
    this.error,
    this.modelVersion = 'unknown',
  });

  const SpeechTranscription.failure({
    required this.language,
    required AsrErrorCode this.error,
  }) : text = '',
       confidence = 0,
       modelVersion = 'unknown';

  final String text;
  final double confidence;
  final String language;

  /// Null on success. The specific code matters to the capture screen, which
  /// tells the worker *why* it is falling back to typing.
  final AsrErrorCode? error;

  final String modelVersion;

  bool get isUsable => error == null && text.trim().isNotEmpty && confidence >= .5;

  /// The coarse §8 category, for code that only needs to branch on kind.
  AsrError? get legacyError => switch (error) {
    null => null,
    AsrErrorCode.unavailable ||
    AsrErrorCode.modelNotReady ||
    AsrErrorCode.lowMemory => AsrError.unavailable,
    AsrErrorCode.unsupportedLanguage => AsrError.unsupportedLanguage,
    AsrErrorCode.noSpeechDetected => AsrError.noSpeechDetected,
    AsrErrorCode.tooLong => AsrError.tooLong,
    AsrErrorCode.corruptAudio ||
    AsrErrorCode.inferenceFailed ||
    AsrErrorCode.timeout => AsrError.inferenceFailed,
  };
}

/// App-level ASR boundary for the form and talk flows.
///
/// This is a thin presentation-facing shape over [AsrService]; the choice of
/// engine (mock, dev HTTP bridge, on-device ONNX) is made once, in
/// `AsrServiceFactory`, and is invisible here.
abstract interface class SpeechToTextService {
  Future<SpeechTranscription> transcribeDraft(
    String audioFilePath, {
    String language = 'hi',
  });

  Future<String> transcribe(String audioFilePath, {String language = 'hi'});
}

/// Adapts the [AsrService] boundary onto [SpeechToTextService].
///
/// Confidence banding lives here rather than in the engines: every engine
/// returns a raw posterior, and one policy decides whether that is good enough
/// to show as a draft. Below the floor the transcript is dropped entirely — a
/// blank draft is worse than no draft, because it invites the worker to accept
/// nothing as something (§8.3).
class AsrSpeechToTextService implements SpeechToTextService {
  const AsrSpeechToTextService(this.asr, {this.thresholds = const AsrThresholds()});

  final AsrService asr;
  final AsrThresholds thresholds;

  @override
  Future<String> transcribe(String audioFilePath, {String language = 'hi'}) async =>
      (await transcribeDraft(audioFilePath, language: language)).text;

  @override
  Future<SpeechTranscription> transcribeDraft(
    String audioFilePath, {
    String language = 'hi',
  }) async {
    final result = await asr.transcribe(audioFilePath, language: language);
    if (result.hasError) {
      return SpeechTranscription.failure(language: result.language, error: result.error!);
    }
    if (result.isEmpty || result.confidence < thresholds.floor) {
      return SpeechTranscription.failure(
        language: result.language,
        error: AsrErrorCode.noSpeechDetected,
      );
    }
    return SpeechTranscription(
      text: result.text,
      confidence: result.confidence,
      language: result.language,
      modelVersion: result.modelVersion,
    );
  }
}

/// §8.3 confidence bands. Configuration, not logic: a deployment can tighten
/// them without touching the decision code.
class AsrThresholds {
  const AsrThresholds({this.high = 0.75, this.floor = 0.50})
    : assert(floor <= high, 'floor must not exceed high');

  final double high;
  final double floor;
}
