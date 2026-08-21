/// The app-wide ASR boundary.
///
/// Everything above this line (triage capture, the human gate, extraction)
/// depends only on [AsrService] and [AsrResult]. Everything below it — a mock,
/// a dev HTTP bridge, on-device ONNX Runtime — is swapped by
/// `AsrServiceFactory` and is invisible to the clinical path.
///
/// ASR is never on the critical path: a failed transcription must produce an
/// [AsrResult] carrying an [AsrErrorCode], never an exception, so the capture
/// screen can route the worker to manual entry instead of blocking the form.
library;

/// Why a transcription did not produce usable text.
///
/// The wire names are the contract with the native engines; both the Kotlin and
/// the Swift implementation return exactly these strings in the `error` field.
enum AsrErrorCode {
  /// No ASR engine on this build/platform, or the method channel is missing.
  unavailable,

  /// The model pack is absent, incomplete, or failed checksum verification.
  modelNotReady,

  /// The device did not have enough free RAM to load the encoder session.
  lowMemory,

  /// The pack has no vocabulary/mask for the requested language.
  unsupportedLanguage,

  /// The recording was empty, silent, or decoded to too few samples.
  noSpeechDetected,

  /// The utterance exceeded the capture cap.
  tooLong,

  /// The audio file could not be decoded (bad header, truncated, wrong format).
  corruptAudio,

  /// The graph loaded but inference or decoding failed.
  inferenceFailed,

  /// The engine did not answer within the allowed budget.
  timeout;

  static const _byWireName = <String, AsrErrorCode>{
    'unavailable': AsrErrorCode.unavailable,
    'model_not_ready': AsrErrorCode.modelNotReady,
    'low_memory': AsrErrorCode.lowMemory,
    'unsupported_language': AsrErrorCode.unsupportedLanguage,
    'no_speech_detected': AsrErrorCode.noSpeechDetected,
    'too_long': AsrErrorCode.tooLong,
    'corrupt_audio': AsrErrorCode.corruptAudio,
    'inference_failed': AsrErrorCode.inferenceFailed,
    'timeout': AsrErrorCode.timeout,
  };

  /// Parses a native `error` field. An unrecognised non-empty value is treated
  /// as a generic inference failure rather than being silently dropped, because
  /// dropping it would turn a failure into an empty-but-successful transcript.
  static AsrErrorCode? fromWireName(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return _byWireName[value.trim()] ?? AsrErrorCode.inferenceFailed;
  }

  String get wireName => switch (this) {
    AsrErrorCode.unavailable => 'unavailable',
    AsrErrorCode.modelNotReady => 'model_not_ready',
    AsrErrorCode.lowMemory => 'low_memory',
    AsrErrorCode.unsupportedLanguage => 'unsupported_language',
    AsrErrorCode.noSpeechDetected => 'no_speech_detected',
    AsrErrorCode.tooLong => 'too_long',
    AsrErrorCode.corruptAudio => 'corrupt_audio',
    AsrErrorCode.inferenceFailed => 'inference_failed',
    AsrErrorCode.timeout => 'timeout',
  };
}

/// One transcription attempt.
///
/// A result with a non-null [error] always has empty [text] and zero
/// [confidence], so no caller can mistake a failure for a weak-but-usable
/// draft.
class AsrResult {
  const AsrResult({
    required this.text,
    required this.confidence,
    required this.language,
    this.error,
    this.durationMs = 0,
    this.modelVersion = 'unknown',
  });

  const AsrResult.failure({
    required AsrErrorCode this.error,
    required this.language,
    this.durationMs = 0,
    this.modelVersion = 'unknown',
  }) : text = '',
       confidence = 0;

  /// The recognised utterance. Empty whenever [error] is set.
  final String text;

  /// Mean per-frame posterior of the emitted tokens, 0..1.
  final double confidence;

  /// The language the engine actually decoded with (BCP-47 primary subtag).
  final String language;

  /// Null on success.
  final AsrErrorCode? error;

  /// Wall-clock cost of the attempt, for telemetry and the dev bridge.
  final int durationMs;

  final String modelVersion;

  bool get hasError => error != null;

  bool get isEmpty => text.trim().isEmpty;

  /// Whether this result may be shown to the worker as a draft at all.
  /// The confidence *band* (show / show-with-caution) is decided separately by
  /// `AsrConfidencePolicy`; this only rules out results that carry no signal.
  bool get isUsable => !hasError && !isEmpty;

  AsrResult copyWith({
    String? text,
    double? confidence,
    String? language,
    AsrErrorCode? error,
    bool clearError = false,
    int? durationMs,
    String? modelVersion,
  }) => AsrResult(
    text: text ?? this.text,
    confidence: confidence ?? this.confidence,
    language: language ?? this.language,
    error: clearError ? null : (error ?? this.error),
    durationMs: durationMs ?? this.durationMs,
    modelVersion: modelVersion ?? this.modelVersion,
  );

  Map<String, Object?> toJson() => {
    'text': text,
    'confidence': confidence,
    'language': language,
    'error': error?.wireName,
    'duration_ms': durationMs,
    'model_version': modelVersion,
  };

  /// Decodes the map returned by a native engine or the dev HTTP bridge.
  ///
  /// Anything malformed becomes an [AsrErrorCode.inferenceFailed] result rather
  /// than a thrown [TypeError], because this runs on the capture path.
  factory AsrResult.fromWire(Map<Object?, Object?> raw, {required String requestedLanguage}) {
    final error = AsrErrorCode.fromWireName(raw['error'] as String?);
    final language = (raw['language'] as String?)?.trim();
    final resolvedLanguage =
        language == null || language.isEmpty ? requestedLanguage : language;
    if (error != null) {
      return AsrResult.failure(
        error: error,
        language: resolvedLanguage,
        durationMs: (raw['duration_ms'] as num?)?.toInt() ?? 0,
        modelVersion: raw['model_version'] as String? ?? 'unknown',
      );
    }
    return AsrResult(
      text: raw['text'] as String? ?? '',
      confidence: ((raw['confidence'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
      language: resolvedLanguage,
      durationMs: (raw['duration_ms'] as num?)?.toInt() ?? 0,
      modelVersion: raw['model_version'] as String? ?? 'unknown',
    );
  }
}

/// The contract every ASR implementation honours.
///
/// Implementations must not throw. Any failure — missing model, unreadable
/// audio, native crash, timeout — is reported as an [AsrResult] with an
/// [AsrErrorCode].
abstract interface class AsrService {
  Future<AsrResult> transcribe(String audioPath, {required String language});
}

/// Normalises `hi-IN`, `hi_IN`, `HI` to the `hi` the pack indexes by.
String normaliseAsrLanguage(String language) =>
    language.trim().toLowerCase().split(RegExp('[-_]')).first;
