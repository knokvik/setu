import Foundation

/// The `error` strings the Dart side (`AsrErrorCode`) understands.
///
/// Kept identical to the Kotlin `AsrError` constants so one Dart switch covers
/// both platforms.
enum AsrError {
  static let unavailable = "unavailable"
  static let modelNotReady = "model_not_ready"
  static let lowMemory = "low_memory"
  static let unsupportedLanguage = "unsupported_language"
  static let noSpeechDetected = "no_speech_detected"
  static let tooLong = "too_long"
  static let corruptAudio = "corrupt_audio"
  static let inferenceFailed = "inference_failed"
}

/// A failure the caller should surface as a typed `error`, not a crash.
struct AsrEngineError: Error {
  let code: String
  let message: String

  init(_ code: String, _ message: String) {
    self.code = code
    self.message = message
  }
}
