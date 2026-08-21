enum AsrError {
  /// No engine installed, or the model failed to load.
  unavailable,

  /// The model loaded but inference failed.
  inferenceFailed,

  /// Audio was empty, too short, or all silence.
  noSpeechDetected,

  /// The utterance exceeded the §8.1 45-second cap.
  tooLong,

  /// Requested language has no model on this device.
  unsupportedLanguage,
}

extension AsrErrorX on AsrError {
  String get wireName => switch (this) {
    AsrError.unavailable => 'UNAVAILABLE',
    AsrError.inferenceFailed => 'INFERENCE_FAILED',
    AsrError.noSpeechDetected => 'NO_SPEECH_DETECTED',
    AsrError.tooLong => 'TOO_LONG',
    AsrError.unsupportedLanguage => 'UNSUPPORTED_LANGUAGE',
  };
}

class AsrResult {
  const AsrResult({
    required this.text,
    required this.confidence,
    required this.languageDetected,
    required this.durationMs,
    this.engineError,
    this.modelVersion = 'unknown',
  });

  /// A failed transcription. Text is empty and confidence is zero, so no
  /// downstream code can mistake it for a weak-but-usable result.
  const AsrResult.failed({
    required AsrError error,
    required this.languageDetected,
    this.durationMs = 0,
    this.modelVersion = 'unknown',
  }) : text = '',
       confidence = 0,
       engineError = error;

  final String text;

  /// 0..1, mean over tokens.
  final double confidence;
  final String languageDetected;
  final int durationMs;
  final AsrError? engineError;
  final String modelVersion;

  bool get hasError => engineError != null;
  bool get isEmpty => text.trim().isEmpty;

  Map<String, dynamic> toJson() => {
    'text': text,
    'confidence': confidence,
    'language_detected': languageDetected,
    'duration_ms': durationMs,
    'engine_error': engineError?.wireName,
    'model_version': modelVersion,
  };
}
