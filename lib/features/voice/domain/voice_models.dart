/// Domain contracts shared by the model-pack, mic, and presentation layers.
///
/// These types intentionally do not know about Flutter, files, HTTP, or the
/// clinical rule engine. ASR is a draft-producing capability, not a source of
/// clinical truth.
///
/// The model pack itself is not modelled here: `lib/services/model_repository.dart`
/// owns its location, its verification, and the state the settings UI renders.
library;

enum MicMode { form, talk }

enum MicStatus { ready, listening, processing, error, manualFallback }

extension MicStatusX on MicStatus {
  String get wireName => switch (this) {
    MicStatus.ready => 'READY',
    MicStatus.listening => 'LISTENING',
    MicStatus.processing => 'PROCESSING',
    MicStatus.error => 'ERROR',
    MicStatus.manualFallback => 'MANUAL_FALLBACK',
  };
}

enum TalkSide { myLanguage, otherLanguage }

class VoiceLanguage {
  const VoiceLanguage({
    required this.code,
    required this.nativeName,
    required this.englishName,
  });

  final String code;
  final String nativeName;
  final String englishName;

  String get label => '$nativeName · $englishName';
}

const voiceLanguages = <VoiceLanguage>[
  VoiceLanguage(code: 'hi', nativeName: 'हिंदी', englishName: 'Hindi'),
  VoiceLanguage(code: 'mr', nativeName: 'मराठी', englishName: 'Marathi'),
  VoiceLanguage(code: 'en', nativeName: 'English', englishName: 'English'),
];

VoiceLanguage voiceLanguageForCode(String code) => voiceLanguages.firstWhere(
  (language) => language.code == code.toLowerCase().split(RegExp('[-_]')).first,
  orElse: () => voiceLanguages.first,
);

class LanguageSession {
  const LanguageSession({this.myLanguage = 'hi', this.otherLanguage = 'mr'});

  final String myLanguage;
  final String otherLanguage;

  LanguageSession copyWith({String? myLanguage, String? otherLanguage}) =>
      LanguageSession(
        myLanguage: myLanguage ?? this.myLanguage,
        otherLanguage: otherLanguage ?? this.otherLanguage,
      );

  LanguageSession swap() => LanguageSession(
    myLanguage: otherLanguage,
    otherLanguage: myLanguage,
  );
}
