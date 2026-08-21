import 'dart:io';
import 'dart:typed_data';

import 'package:core_asr/core_asr.dart';
import 'package:flutter/services.dart';

import '../../../voice/data/model_pack_manager.dart';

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
    required this.error,
  }) : text = '',
       confidence = 0,
       modelVersion = 'unknown';

  final String text;
  final double confidence;
  final String language;
  final AsrError? error;
  final String modelVersion;

  bool get isUsable => error == null && text.trim().isNotEmpty && confidence >= .5;
}

/// App-level ASR boundary. The legacy [transcribe] method remains available
/// for existing form screens; new flows use [transcribeDraft] for confidence,
/// model version, and fallback reason.
abstract interface class SpeechToTextService {
  Future<SpeechTranscription> transcribeDraft(
    String audioFilePath, {
    String language = 'hi',
  });

  Future<String> transcribe(String audioFilePath, {String language = 'hi'});
}

class MockSpeechToTextService implements SpeechToTextService {
  const MockSpeechToTextService();

  @override
  Future<String> transcribe(String audioFilePath, {String language = 'hi'}) async =>
      (await transcribeDraft(audioFilePath, language: language)).text;

  @override
  Future<SpeechTranscription> transcribeDraft(
    String audioFilePath, {
    String language = 'hi',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final text = switch (language.split(RegExp('[-_]')).first) {
      'mr' => 'मुलाला ताप आहे आणि श्वास जलद चालू आहे',
      'en' => 'The child has fever and is breathing fast',
      _ => 'बच्चे को बुखार है और सांस तेज चल रही है',
    };
    return SpeechTranscription(
      text: text,
      confidence: .82,
      language: language,
      modelVersion: 'mock-1.0.0',
    );
  }
}

/// Platform bridge for the real on-device ONNX Runtime implementation.
/// Native code receives paths inside private app storage, never APK assets or
/// network URLs.
class MethodChannelOnnxInferenceBackend implements OnnxInferenceBackend {
  const MethodChannelOnnxInferenceBackend({this.channel = const MethodChannel('setu/onnx_asr')});

  final MethodChannel channel;

  @override
  Future<AsrResult> transcribe({
    required String packPath,
    required List<int> pcm,
    required int sampleRate,
    required String language,
  }) async {
    try {
      final raw = await channel.invokeMethod<Map<Object?, Object?>>('transcribe', {
        'pack_path': packPath,
        'pcm_s16': Int16List.fromList(pcm),
        'sample_rate': sampleRate,
        'language': language,
      });
      if (raw == null) {
        return AsrResult.failed(error: AsrError.inferenceFailed, languageDetected: language);
      }
      return AsrResult(
        text: raw['text'] as String? ?? '',
        confidence: (raw['confidence'] as num?)?.toDouble() ?? 0,
        languageDetected: raw['language_detected'] as String? ?? language,
        durationMs: (raw['duration_ms'] as num?)?.toInt() ?? 0,
        modelVersion: raw['model_version'] as String? ?? 'indicconformer-unknown',
        engineError: _errorFromWire(raw['error'] as String?),
      );
    } on MissingPluginException {
      return AsrResult.failed(error: AsrError.unavailable, languageDetected: language);
    } on PlatformException {
      return AsrResult.failed(error: AsrError.inferenceFailed, languageDetected: language);
    }
  }

  static AsrError? _errorFromWire(String? value) => switch (value) {
    'UNAVAILABLE' => AsrError.unavailable,
    'NO_SPEECH_DETECTED' => AsrError.noSpeechDetected,
    'TOO_LONG' => AsrError.tooLong,
    'UNSUPPORTED_LANGUAGE' => AsrError.unsupportedLanguage,
    'INFERENCE_FAILED' => AsrError.inferenceFailed,
    _ => null,
  };
}

abstract interface class OnnxInferenceBackend {
  Future<AsrResult> transcribe({
    required String packPath,
    required List<int> pcm,
    required int sampleRate,
    required String language,
  });
}

/// Real service switch. A missing pack or unavailable native bridge becomes a
/// typed failure, so the UI can offer typing instead of blocking assessment.
class OnnxSpeechToTextService implements SpeechToTextService {
  OnnxSpeechToTextService({
    required this.modelPackManager,
    OnnxInferenceBackend? backend,
  }) : backend = backend ?? const MethodChannelOnnxInferenceBackend();

  final ModelPackManager modelPackManager;
  final OnnxInferenceBackend backend;

  @override
  Future<String> transcribe(String audioFilePath, {String language = 'hi'}) async =>
      (await transcribeDraft(audioFilePath, language: language)).text;

  @override
  Future<SpeechTranscription> transcribeDraft(
    String audioFilePath, {
    String language = 'hi',
  }) async {
    if (!modelPackManager.state.isReady) {
      return SpeechTranscription.failure(language: language, error: AsrError.unavailable);
    }
    if (!modelPackManager.supportsLanguage(language)) {
      return SpeechTranscription.failure(language: language, error: AsrError.unsupportedLanguage);
    }
    try {
      final audio = await WavPcmReader.read(File(audioFilePath));
      final result = await backend.transcribe(
        packPath: modelPackManager.state.packPath!,
        pcm: audio.samples,
        sampleRate: audio.sampleRate,
        language: language,
      );
      final route = AsrConfidencePolicy.route(result);
      return SpeechTranscription(
        text: route == AsrRoute.manualFallback ? '' : result.text,
        confidence: result.confidence,
        language: result.languageDetected,
        error: result.engineError ?? (route == AsrRoute.manualFallback ? AsrError.inferenceFailed : null),
        modelVersion: result.modelVersion,
      );
    } on FormatException {
      return SpeechTranscription.failure(language: language, error: AsrError.inferenceFailed);
    } on Object {
      return SpeechTranscription.failure(language: language, error: AsrError.inferenceFailed);
    }
  }
}

class WavAudio {
  const WavAudio({required this.samples, required this.sampleRate});

  final List<int> samples;
  final int sampleRate;
}

/// Minimal PCM WAV reader for the recorder contract: 16-bit, mono, 16 kHz.
class WavPcmReader {
  const WavPcmReader._();

  static Future<WavAudio> read(File file) async {
    final bytes = await file.readAsBytes();
    if (bytes.length < 44 || _ascii(bytes, 0, 4) != 'RIFF' || _ascii(bytes, 8, 4) != 'WAVE') {
      throw const FormatException('Not a RIFF/WAVE file');
    }

    var offset = 12;
    int? sampleRate;
    int? channels;
    int? bitsPerSample;
    Uint8List? samplesBytes;
    while (offset + 8 <= bytes.length) {
      final chunkId = _ascii(bytes, offset, 4);
      final chunkSize = _u32(bytes, offset + 4);
      final dataStart = offset + 8;
      final dataEnd = dataStart + chunkSize;
      if (dataEnd > bytes.length) throw const FormatException('Truncated WAV chunk');
      if (chunkId == 'fmt ' && chunkSize >= 16) {
        final format = _u16(bytes, dataStart);
        channels = _u16(bytes, dataStart + 2);
        sampleRate = _u32(bytes, dataStart + 4);
        bitsPerSample = _u16(bytes, dataStart + 14);
        if (format != 1) throw const FormatException('WAV is not PCM');
      } else if (chunkId == 'data') {
        samplesBytes = Uint8List.sublistView(bytes, dataStart, dataEnd);
      }
      offset = dataEnd + (chunkSize.isOdd ? 1 : 0);
    }
    if (sampleRate != 16000 || channels != 1 || bitsPerSample != 16 || samplesBytes == null) {
      throw const FormatException('Expected 16 kHz mono 16-bit PCM WAV');
    }

    final samples = <int>[];
    final data = ByteData.sublistView(samplesBytes);
    for (var index = 0; index + 1 < samplesBytes.length; index += 2) {
      samples.add(data.getInt16(index, Endian.little));
    }
    return WavAudio(samples: samples, sampleRate: sampleRate!);
  }

  static String _ascii(Uint8List bytes, int offset, int length) =>
      String.fromCharCodes(bytes.sublist(offset, offset + length));

  static int _u16(Uint8List bytes, int offset) =>
      ByteData.sublistView(bytes).getUint16(offset, Endian.little);

  static int _u32(Uint8List bytes, int offset) =>
      ByteData.sublistView(bytes).getUint32(offset, Endian.little);
}
