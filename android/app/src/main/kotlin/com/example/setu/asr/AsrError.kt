package com.example.setu.asr

/**
 * The `error` strings the Dart side (`AsrErrorCode`) understands.
 *
 * Every failure inside the engine is mapped onto one of these and returned in
 * the result map. Nothing throws across the method channel.
 */
object AsrError {
    const val UNAVAILABLE = "unavailable"
    const val MODEL_NOT_READY = "model_not_ready"
    const val LOW_MEMORY = "low_memory"
    const val UNSUPPORTED_LANGUAGE = "unsupported_language"
    const val NO_SPEECH_DETECTED = "no_speech_detected"
    const val TOO_LONG = "too_long"
    const val CORRUPT_AUDIO = "corrupt_audio"
    const val INFERENCE_FAILED = "inference_failed"
}
