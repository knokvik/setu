import 'package:flutter/foundation.dart';

import 'mic_router.dart';
import '../domain/voice_models.dart';
import '../../triage/data/services/speech_to_text_service.dart';

class FormVoiceState {
  const FormVoiceState({
    this.status = MicStatus.ready,
    this.language = 'hi',
    this.audioPath,
    this.transcription,
    this.error,
  });

  final MicStatus status;
  final String language;
  final String? audioPath;
  final SpeechTranscription? transcription;
  final String? error;

  bool get canUseDraft => transcription?.isUsable == true;
  bool get showManualFallback => status == MicStatus.manualFallback || error != null;
}

/// Coordinates short form utterances. It never dispatches an assessment event
/// and never calls the rule engine; the screen owns the draft-to-Human-Gate
/// handoff.
class FormVoiceController extends ChangeNotifier {
  FormVoiceController({required MicRouter router}) : _router = router;

  final MicRouter _router;
  FormVoiceState _state = const FormVoiceState();

  FormVoiceState get state => _state;

  Future<void> start({required String language}) async {
    _set(FormVoiceState(status: MicStatus.listening, language: language));
    try {
      final path = await _router.start(MicMode.form);
      _set(FormVoiceState(
        status: MicStatus.listening,
        language: language,
        audioPath: path,
      ));
    } on Object catch (error) {
      _set(FormVoiceState(
        status: MicStatus.error,
        language: language,
        error: '$error',
      ));
    }
  }

  Future<void> stop() async {
    final language = _state.language;
    _set(FormVoiceState(
      status: MicStatus.processing,
      language: language,
      audioPath: _state.audioPath,
    ));
    try {
      final transcription = await _router.stopAndTranscribe(language: language);
      _set(FormVoiceState(
        status: transcription.isUsable ? MicStatus.ready : MicStatus.manualFallback,
        language: language,
        audioPath: _state.audioPath,
        transcription: transcription,
        error: transcription.isUsable
            ? null
            : 'Voice transcription unavailable. Manual entry is available.',
      ));
    } on Object catch (error) {
      _set(FormVoiceState(
        status: MicStatus.manualFallback,
        language: language,
        audioPath: _state.audioPath,
        error: 'Voice transcription unavailable. Manual entry is available.',
      ));
    }
  }

  Future<void> cancel() async {
    await _router.cancel();
    _set(FormVoiceState(language: _state.language));
  }

  void setLanguage(String language) => _set(FormVoiceState(language: language));

  void clearDraft() => _set(FormVoiceState(language: _state.language));

  void _set(FormVoiceState next) {
    _state = next;
    notifyListeners();
  }
}
