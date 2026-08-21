import '../../triage/data/services/audio_recorder_service.dart';
import '../../triage/data/services/speech_to_text_service.dart';
import 'package:core_asr/core_asr.dart';
import '../data/model_pack_manager.dart';
import '../domain/voice_models.dart';

/// One hardware recorder, routed into independent software modes.
class MicRouter {
  MicRouter({
    required this.recorder,
    required this.speech,
    required this.modelPackManager,
  });

  final AudioRecorderService recorder;
  final SpeechToTextService speech;
  final ModelPackManager modelPackManager;

  MicMode? _activeMode;

  MicMode? get activeMode => _activeMode;

  Future<String> start(MicMode mode) async {
    if (_activeMode != null) {
      throw StateError('The microphone is already active for $_activeMode');
    }
    _activeMode = mode;
    try {
      return await recorder.start();
    } catch (_) {
      _activeMode = null;
      rethrow;
    }
  }

  Future<SpeechTranscription> stopAndTranscribe({required String language}) async {
    final mode = _activeMode;
    if (mode == null) {
      return SpeechTranscription.failure(
        language: language,
        error: AsrError.inferenceFailed,
      );
    }
    final path = await recorder.stop();
    _activeMode = null;
    if (path == null) {
      return SpeechTranscription.failure(
        language: language,
        error: AsrError.noSpeechDetected,
      );
    }
    return speech.transcribeDraft(path, language: language);
  }

  Future<void> cancel() async {
    await recorder.cancel();
    _activeMode = null;
  }
}
