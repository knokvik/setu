import 'package:flutter/foundation.dart';

import '../../triage/data/services/speech_to_text_service.dart';
import '../domain/voice_models.dart';
import 'mic_router.dart';

abstract interface class TextToSpeechHook {
  Future<void> speak(String text, {required String language});
}

class NoopTextToSpeechHook implements TextToSpeechHook {
  const NoopTextToSpeechHook();

  @override
  Future<void> speak(String text, {required String language}) async {}
}

class TalkTurn {
  const TalkTurn({
    required this.side,
    required this.language,
    required this.text,
    required this.confidence,
    required this.createdAt,
    this.modelVersion = 'unknown',
  });

  final TalkSide side;
  final String language;
  final String text;
  final double confidence;
  final DateTime createdAt;
  final String modelVersion;
}

class LiveTalkState {
  const LiveTalkState({
    this.session = const LanguageSession(),
    this.status = MicStatus.ready,
    this.activeSide,
    this.turns = const [],
    this.error,
  });

  final LanguageSession session;
  final MicStatus status;
  final TalkSide? activeSide;
  final List<TalkTurn> turns;
  final String? error;

  String languageFor(TalkSide side) =>
      side == TalkSide.myLanguage ? session.myLanguage : session.otherLanguage;
}

/// Talk mode is intentionally transcript-only. It has no reference to
/// AssessmentSession and cannot submit a clinical decision.
class LiveTalkController extends ChangeNotifier {
  LiveTalkController({required MicRouter router, TextToSpeechHook? tts})
    : _router = router,
      _tts = tts ?? const NoopTextToSpeechHook();

  final MicRouter _router;
  final TextToSpeechHook _tts;
  LiveTalkState _state = const LiveTalkState();

  LiveTalkState get state => _state;

  void setMyLanguage(String code) => _set(_state.copyWith(
    session: _state.session.copyWith(myLanguage: code),
  ));

  void setOtherLanguage(String code) => _set(_state.copyWith(
    session: _state.session.copyWith(otherLanguage: code),
  ));

  void swapLanguages() => _set(_state.copyWith(session: _state.session.swap()));

  Future<void> start(TalkSide side) async {
    final language = _state.languageFor(side);
    _set(_state.copyWith(status: MicStatus.listening, activeSide: side, clearError: true));
    try {
      await _router.start(MicMode.talk);
    } on Object catch (error) {
      _set(_state.copyWith(status: MicStatus.error, activeSide: null, error: '$error'));
    }
  }

  Future<void> stop() async {
    final side = _state.activeSide;
    if (side == null) return;
    final language = _state.languageFor(side);
    _set(_state.copyWith(status: MicStatus.processing));
    try {
      final result = await _router.stopAndTranscribe(language: language);
      if (!result.isUsable) {
        _set(_state.copyWith(
          status: MicStatus.manualFallback,
          activeSide: null,
          error: 'Voice transcription unavailable. Type this turn manually.',
        ));
        return;
      }
      final turn = TalkTurn(
        side: side,
        language: language,
        text: result.text,
        confidence: result.confidence,
        modelVersion: result.modelVersion,
        createdAt: DateTime.now(),
      );
      _set(_state.copyWith(
        status: MicStatus.ready,
        activeSide: null,
        turns: [..._state.turns, turn],
        clearError: true,
      ));
    } on Object catch (error) {
      _set(_state.copyWith(
        status: MicStatus.manualFallback,
        activeSide: null,
        error: 'Voice transcription unavailable. Type this turn manually.',
      ));
    }
  }

  Future<void> cancel() async {
    await _router.cancel();
    _set(_state.copyWith(status: MicStatus.ready, activeSide: null));
  }

  Future<void> speak(TalkTurn turn) => _tts.speak(turn.text, language: turn.language);

  void addManualTurn({required TalkSide side, required String text}) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;
    _set(_state.copyWith(
      status: MicStatus.ready,
      turns: [
        ..._state.turns,
        TalkTurn(
          side: side,
          language: _state.languageFor(side),
          text: cleaned,
          confidence: 1,
          modelVersion: 'manual',
          createdAt: DateTime.now(),
        ),
      ],
      clearError: true,
    ));
  }

  void clearTranscript() => _set(_state.copyWith(turns: const []));

  void _set(LiveTalkState next) {
    _state = next;
    notifyListeners();
  }
}

extension on LiveTalkState {
  LiveTalkState copyWith({
    LanguageSession? session,
    MicStatus? status,
    TalkSide? activeSide,
    bool clearActiveSide = false,
    List<TalkTurn>? turns,
    String? error,
    bool clearError = false,
  }) => LiveTalkState(
    session: session ?? this.session,
    status: status ?? this.status,
    activeSide: clearActiveSide ? null : (activeSide ?? this.activeSide),
    turns: turns ?? this.turns,
    error: clearError ? null : (error ?? this.error),
  );
}
