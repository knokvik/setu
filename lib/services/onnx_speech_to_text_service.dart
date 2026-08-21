import 'dart:io';

import 'package:flutter/services.dart';

import 'asr_service.dart';
import 'model_repository.dart';

/// On-device inference over ONNX Runtime Mobile, through the platform channel.
///
/// The Dart side stays thin on purpose: it checks the pack is ready, resolves
/// the language, and hands the native engine the one path that
/// [ModelRepository] owns. Preprocessing, the encoder, and CTC decoding all run
/// natively so a 700 MB graph never crosses the channel.
///
/// The native side is contractually forbidden from throwing: every failure —
/// missing pack, low memory, corrupt audio, OOM mid-inference — comes back as
/// an `error` string in the result map. The `on PlatformException` arm here is
/// a belt-and-braces net for a native bug, not the expected path.
class OnnxSpeechToTextService implements AsrService {
  OnnxSpeechToTextService({
    required this.modelRepository,
    MethodChannel? channel,
    this.timeout = const Duration(seconds: 60),
  }) : channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'setu/onnx_asr';

  final ModelRepository modelRepository;
  final MethodChannel channel;

  /// Upper bound on one native call. A wedged session must not leave the
  /// capture screen spinning forever; it becomes a timeout and routes to
  /// manual entry like any other failure.
  final Duration timeout;

  @override
  Future<AsrResult> transcribe(String audioPath, {required String language}) async {
    final resolved = normaliseAsrLanguage(language);

    if (!modelRepository.isModelReady()) {
      return AsrResult.failure(error: AsrErrorCode.modelNotReady, language: resolved);
    }
    if (!modelRepository.supportsLanguage(resolved)) {
      return AsrResult.failure(
        error: AsrErrorCode.unsupportedLanguage,
        language: resolved,
      );
    }
    if (!await File(audioPath).exists()) {
      return AsrResult.failure(error: AsrErrorCode.corruptAudio, language: resolved);
    }

    final String packPath;
    try {
      packPath = modelRepository.getModelPath();
    } on ModelNotReadyException {
      return AsrResult.failure(error: AsrErrorCode.modelNotReady, language: resolved);
    }

    try {
      final raw = await channel.invokeMapMethod<Object?, Object?>('transcribe', {
        'pack_path': packPath,
        'audio_path': audioPath,
        'sample_rate': 16000,
        'language': resolved,
      }).timeout(timeout);

      if (raw == null) {
        return AsrResult.failure(error: AsrErrorCode.inferenceFailed, language: resolved);
      }
      return AsrResult.fromWire(raw, requestedLanguage: resolved);
    } on MissingPluginException {
      // Platform without the native engine (desktop, web, a test host).
      return AsrResult.failure(error: AsrErrorCode.unavailable, language: resolved);
    } on PlatformException {
      return AsrResult.failure(error: AsrErrorCode.inferenceFailed, language: resolved);
    } on Object {
      return AsrResult.failure(error: AsrErrorCode.timeout, language: resolved);
    }
  }
}
