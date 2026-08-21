import 'package:flutter/foundation.dart';

import 'asr_service.dart';
import 'http_speech_to_text_service.dart';
import 'mock_speech_to_text_service.dart';
import 'model_repository.dart';
import 'onnx_speech_to_text_service.dart';

/// Which ASR implementation a build runs.
enum AsrBackend {
  /// Deterministic canned transcripts. Demo and test builds.
  mock,

  /// Local FastAPI reference bridge. Development only.
  http,

  /// On-device ONNX Runtime. The only backend a release build may use.
  onnx,
}

/// Chooses the ASR implementation for this build.
///
/// Selection order:
///   1. `--dart-define=SETU_ASR_BACKEND=mock|http|onnx`
///   2. release builds → [AsrBackend.onnx], unconditionally
///   3. debug/profile default → [AsrBackend.mock]
///
/// The release rule is not a default that a flag can override: in a release
/// build [resolveBackend] ignores `SETU_ASR_BACKEND` entirely. A shipped app
/// must not be one `--dart-define` away from posting patient audio to a
/// developer's laptop, and `kReleaseMode` is a compile-time constant, so the
/// tree shaker also drops `HttpSpeechToTextService` and
/// `MockSpeechToTextService` from the release binary.
abstract final class AsrServiceFactory {
  /// Overridden with `--dart-define=SETU_ASR_BACKEND=...`.
  static const backendFlag = String.fromEnvironment('SETU_ASR_BACKEND');

  /// Overridden with `--dart-define=SETU_ASR_BRIDGE_URL=...`.
  /// `10.0.2.2` is the host loopback as seen from the Android emulator.
  static const bridgeUrl = String.fromEnvironment(
    'SETU_ASR_BRIDGE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static AsrBackend resolveBackend() {
    if (kReleaseMode) return AsrBackend.onnx;
    return switch (backendFlag.trim().toLowerCase()) {
      'onnx' => AsrBackend.onnx,
      'http' => AsrBackend.http,
      'mock' => AsrBackend.mock,
      _ => AsrBackend.mock,
    };
  }

  static AsrService create({required ModelRepository modelRepository}) {
    if (kReleaseMode) {
      return OnnxSpeechToTextService(modelRepository: modelRepository);
    }
    return switch (resolveBackend()) {
      AsrBackend.onnx => OnnxSpeechToTextService(modelRepository: modelRepository),
      AsrBackend.http => HttpSpeechToTextService(baseUrl: bridgeUrl),
      AsrBackend.mock => const MockSpeechToTextService(),
    };
  }
}
