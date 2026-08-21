/// Domain contracts shared by the model-pack, mic, and presentation layers.
///
/// These types intentionally do not know about Flutter, files, HTTP, or the
/// clinical rule engine. ASR is a draft-producing capability, not a source of
/// clinical truth.

enum ModelPackStatus { notInstalled, downloading, ready, failed }

extension ModelPackStatusX on ModelPackStatus {
  String get wireName => switch (this) {
    ModelPackStatus.notInstalled => 'NOT_INSTALLED',
    ModelPackStatus.downloading => 'DOWNLOADING',
    ModelPackStatus.ready => 'READY',
    ModelPackStatus.failed => 'FAILED',
  };
}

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

class ModelPackFileSpec {
  const ModelPackFileSpec({
    required this.relativePath,
    required this.url,
    required this.sha256,
  });

  final String relativePath;
  final Uri url;
  final String sha256;
}

class ModelPackManifest {
  const ModelPackManifest({
    required this.id,
    required this.version,
    required this.files,
    required this.languages,
    this.displayName = 'IndicConformer Hindi voice pack',
  });

  final String id;
  final String version;
  final String displayName;
  final List<ModelPackFileSpec> files;
  final Set<String> languages;

  String get fingerprint => '$id-$version';
}

class ModelPackState {
  const ModelPackState({
    required this.status,
    this.packPath,
    this.progress = 0,
    this.error,
    this.completedFiles = 0,
    this.totalFiles = 0,
  });

  const ModelPackState.notInstalled()
    : this(status: ModelPackStatus.notInstalled);

  final ModelPackStatus status;
  final String? packPath;
  final double progress;
  final String? error;
  final int completedFiles;
  final int totalFiles;

  bool get isReady => status == ModelPackStatus.ready && packPath != null;

  ModelPackState copyWith({
    ModelPackStatus? status,
    String? packPath,
    bool clearPackPath = false,
    double? progress,
    String? error,
    bool clearError = false,
    int? completedFiles,
    int? totalFiles,
  }) => ModelPackState(
    status: status ?? this.status,
    packPath: clearPackPath ? null : (packPath ?? this.packPath),
    progress: progress ?? this.progress,
    error: clearError ? null : (error ?? this.error),
    completedFiles: completedFiles ?? this.completedFiles,
    totalFiles: totalFiles ?? this.totalFiles,
  );
}
