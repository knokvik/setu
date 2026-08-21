/// Owns the on-device IndicConformer model pack.
///
/// This file is the **only** place in the app that knows where the pack lives.
/// Nothing else may join paths against the models directory, stat it, write to
/// it, or hand a user-chosen path to an engine: everyone asks
/// [ModelRepository.getModelPath] and gets the one fixed internal location, or
/// an exception if the pack is not verified-ready.
///
/// The pack is a directory, not a single blob (the encoder alone is ~650 MB and
/// the decoder, vocabulary, language masks and preprocessor coefficients are
/// separate files), so a download is: stream every manifest entry to a staging
/// directory outside the final path, SHA-256 each one as it lands, and only
/// then atomically rename staging into place. A half-written pack is therefore
/// never observable as ready — either the previous pack or nothing is.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One file in the pack, with the digest it must hash to.
class ModelFileSpec {
  const ModelFileSpec(this.relativePath, this.sha256, {this.bytes});

  /// Path inside the pack, e.g. `assets/encoder.onnx`.
  final String relativePath;

  final String sha256;

  /// Expected size, used only to make download progress smooth. Null means the
  /// entry contributes equally to progress instead of by weight.
  final int? bytes;
}

/// The set of files an engine needs to transcribe.
///
/// Deliberately minimal: the CTC path needs the encoder, the CTC decoder, the
/// vocabulary, the language masks and the preprocessor coefficients. The RNN-T
/// joint networks are not listed because the app does not decode with RNN-T,
/// and every extra file is download weight on a field device.
class ModelManifest {
  const ModelManifest({
    required this.id,
    required this.version,
    required this.languages,
    required this.files,
  });

  final String id;
  final String version;

  /// Primary language subtags the pack can decode.
  final Set<String> languages;

  final List<ModelFileSpec> files;

  String get fingerprint => '$id@$version';

  /// A single digest over the manifest itself. Stored alongside the installed
  /// pack so a manifest change (new version, corrected checksum, added file)
  /// invalidates the installation without needing a migration.
  String get digest {
    final lines = [
      for (final file in files) '${file.relativePath}:${file.sha256}',
    ]..sort();
    return sha256.convert(utf8.encode('$fingerprint\n${lines.join('\n')}')).toString();
  }
}

/// The pack the app ships against.
///
/// Checksums are the AI4Bharat `indic-conformer-600m` ONNX export.
/// `assets/preprocessor.bin` is produced by `tools/export_preprocessor.py`
/// from the upstream TorchScript `preprocessor.ts`; the native engines read it
/// instead of running TorchScript on device.
abstract final class IndicConformerManifest {
  /// Where a device fetches the pack from. Overridable at build time with
  /// `--dart-define=SETU_ASR_PACK_BASE_URL=...` so a deployment can point at a
  /// regional mirror instead of the public host.
  static const defaultBaseUrl = String.fromEnvironment(
    'SETU_ASR_PACK_BASE_URL',
    defaultValue:
        'https://huggingface.co/yashwork-byte/indic-conformer-600m-int8-onnx/resolve/main',
  );

  static const v1 = ModelManifest(
    id: 'indicconformer-600m',
    version: '1.0.0',
    languages: {'hi', 'mr'},
    files: [
      ModelFileSpec(
        'config.json',
        'e73ac7c3bb85d735b4de38dc275c5f99cfa13824d89a9bb7767824ffb441f4c9',
        bytes: 234,
      ),
      ModelFileSpec(
        'assets/encoder.onnx',
        '2c6804fa6bc7c8b7326f0aefa78fd26699412032d882a898542f95a51b52dfa0',
        bytes: 652623111,
      ),
      ModelFileSpec(
        'assets/ctc_decoder.onnx',
        '9b79abea81daf271e77fcc0e24c9fb76f79e50323d771e1bb6049c972c18f6ea',
        bytes: 23095918,
      ),
      ModelFileSpec(
        'assets/vocab.json',
        'eda380b3ba4507cb0850b6d0666298babe07eaf3f299b2d08f91db4b491a59bf',
        bytes: 96743,
      ),
      ModelFileSpec(
        'assets/language_masks.json',
        'de02a9384ef897b7f97cd416d7f27238e0cb9bf252c56e4a34db562eccf75a63',
        bytes: 862011,
      ),
      ModelFileSpec(
        'assets/preprocessor.bin',
        '697041c4edd4a380a53178eceeae0ab3b4d0fc786291d627e39e6872a13e9733',
        bytes: 83896,
      ),
    ],
  );
}

/// Where a download currently is, for the settings UI.
class ModelDownloadProgress {
  const ModelDownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
    required this.completedFiles,
    required this.totalFiles,
    required this.currentFile,
  });

  final int receivedBytes;

  /// Sum of the manifest's declared sizes. Zero if the manifest omits sizes.
  final int totalBytes;

  final int completedFiles;
  final int totalFiles;
  final String currentFile;

  /// 0..1. Falls back to whole-file counting when sizes are unknown.
  double get fraction {
    if (totalBytes > 0) return (receivedBytes / totalBytes).clamp(0.0, 1.0);
    if (totalFiles == 0) return 0;
    return (completedFiles / totalFiles).clamp(0.0, 1.0);
  }
}

/// Raised when a caller asks for the pack path before the pack is ready.
class ModelNotReadyException implements Exception {
  const ModelNotReadyException(this.message);

  final String message;

  @override
  String toString() => 'ModelNotReadyException: $message';
}

/// Injectable transport, so tests never open a socket.
abstract interface class ModelDownloader {
  /// Streams [source] into [destination], calling [onChunk] with the number of
  /// bytes in each chunk as it is written.
  Future<void> download(
    Uri source,
    File destination, {
    required void Function(int chunkBytes) onChunk,
  });
}

/// Streaming HTTP transport. Never holds a model file in memory.
class HttpModelDownloader implements ModelDownloader {
  const HttpModelDownloader();

  @override
  Future<void> download(
    Uri source,
    File destination, {
    required void Function(int chunkBytes) onChunk,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
    try {
      final response = await (await client.getUrl(source)).close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}', uri: source);
      }
      final sink = destination.openWrite();
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          onChunk(chunk.length);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
    } finally {
      client.close(force: true);
    }
  }
}

class ModelRepository {
  ModelRepository({
    this.manifest = IndicConformerManifest.v1,
    ModelDownloader? downloader,
    Directory? documentsDirectoryOverride,
    Future<SharedPreferences> Function()? preferences,
  }) : _downloader = downloader ?? const HttpModelDownloader(),
       _documentsOverride = documentsDirectoryOverride,
       _preferences = preferences ?? SharedPreferences.getInstance;

  /// Directory name under the app documents directory. Fixed, never derived
  /// from user input.
  static const packDirectorySegments = ['models', 'indic_conformer'];

  /// Where the verified manifest digest of the installed pack is remembered.
  static const installedDigestKey = 'setu.model.indic_conformer.digest';

  final ModelManifest manifest;
  final ModelDownloader _downloader;
  final Directory? _documentsOverride;
  final Future<SharedPreferences> Function() _preferences;

  final _states = StreamController<ModelRepositoryState>.broadcast();

  ModelRepositoryState _state = const ModelRepositoryState.unknown();
  String? _verifiedPath;
  bool _busy = false;

  ModelRepositoryState get state => _state;

  Stream<ModelRepositoryState> get states => _states.stream;

  /// Whether a verified pack is installed.
  ///
  /// Synchronous by design — the capture screen and the service factory read it
  /// on the UI path — so it answers from the result of the last [refresh].
  /// Call [refresh] at startup and after any install.
  bool isModelReady() => _verifiedPath != null;

  /// The fixed internal pack path.
  ///
  /// Throws [ModelNotReadyException] rather than returning a speculative path,
  /// so a caller can never hand an unverified directory to a native engine.
  String getModelPath() {
    final path = _verifiedPath;
    if (path == null) {
      throw const ModelNotReadyException(
        'The IndicConformer pack is not installed or failed verification. '
        'Call refresh()/downloadModel() and check isModelReady() first.',
      );
    }
    return path;
  }

  /// Re-checks the installed pack: every manifest file must exist and hash to
  /// its expected digest, and the stored manifest digest must match the
  /// manifest this build was compiled against.
  ///
  /// Returns the new value of [isModelReady].
  Future<bool> refresh() async {
    try {
      final directory = await _packDirectory();
      if (!await directory.exists()) {
        _verifiedPath = null;
        _emit(const ModelRepositoryState.notInstalled());
        return false;
      }

      final stored = (await _preferences()).getString(installedDigestKey);
      if (stored != manifest.digest) {
        // A different (older) manifest is on disk. Treat as not installed so
        // the next download replaces it wholesale.
        _verifiedPath = null;
        _emit(const ModelRepositoryState.notInstalled());
        return false;
      }

      for (final spec in manifest.files) {
        final file = File(p.join(directory.path, spec.relativePath));
        if (!await file.exists() || await _digestOf(file) != spec.sha256) {
          _verifiedPath = null;
          _emit(ModelRepositoryState.failed(
            'Model file ${spec.relativePath} is missing or corrupt.',
          ));
          return false;
        }
      }

      _verifiedPath = directory.path;
      _emit(ModelRepositoryState.ready(directory.path));
      return true;
    } on Object catch (error) {
      _verifiedPath = null;
      _emit(ModelRepositoryState.failed('$error'));
      return false;
    }
  }

  /// Downloads the pack from [url] and installs it at the fixed internal path.
  ///
  /// [url] is the base the manifest's relative paths hang off, e.g.
  /// `https://models.example.org/indicconformer-600m/1.0.0`. Every file is
  /// streamed to a staging directory and SHA-256 verified as it lands; a
  /// mismatch aborts the whole install and leaves any previous pack untouched.
  /// Only once all files verify is staging renamed onto the final path.
  Future<bool> downloadModel(
    String url, {
    void Function(ModelDownloadProgress progress)? onProgress,
  }) async {
    if (_busy) return isModelReady();
    _busy = true;
    Directory? staging;
    try {
      final base = url.replaceFirst(RegExp(r'/+$'), '');
      final target = await _packDirectory();
      staging = Directory('${target.path}.staging');
      if (await staging.exists()) await staging.delete(recursive: true);
      await staging.create(recursive: true);

      final totalBytes = manifest.files.fold<int>(0, (sum, f) => sum + (f.bytes ?? 0));
      var received = 0;

      void report(int completed, String current) {
        final progress = ModelDownloadProgress(
          receivedBytes: received,
          totalBytes: totalBytes,
          completedFiles: completed,
          totalFiles: manifest.files.length,
          currentFile: current,
        );
        onProgress?.call(progress);
        _emit(ModelRepositoryState.downloading(
          progress: progress.fraction,
          completedFiles: completed,
          totalFiles: manifest.files.length,
        ));
      }

      report(0, manifest.files.first.relativePath);

      for (var index = 0; index < manifest.files.length; index++) {
        final spec = manifest.files[index];
        final destination = File(p.join(staging.path, spec.relativePath));
        await destination.parent.create(recursive: true);

        await _downloader.download(
          Uri.parse('$base/${spec.relativePath}'),
          destination,
          onChunk: (chunkBytes) {
            received += chunkBytes;
            report(index, spec.relativePath);
          },
        );

        final actual = await _digestOf(destination);
        if (actual != spec.sha256) {
          throw StateError(
            'Checksum mismatch for ${spec.relativePath}: '
            'expected ${spec.sha256}, got $actual',
          );
        }
        report(index + 1, spec.relativePath);
      }

      await File(p.join(staging.path, 'pack.json')).writeAsString(
        const JsonEncoder.withIndent('  ').convert({
          'id': manifest.id,
          'version': manifest.version,
          'digest': manifest.digest,
          'languages': manifest.languages.toList()..sort(),
          'installed_at': DateTime.now().toUtc().toIso8601String(),
        }),
      );

      if (await target.exists()) await target.delete(recursive: true);
      await target.parent.create(recursive: true);
      await staging.rename(target.path);
      staging = null;

      await (await _preferences()).setString(installedDigestKey, manifest.digest);
      return await refresh();
    } on Object catch (error) {
      _verifiedPath = null;
      _emit(ModelRepositoryState.failed('$error'));
      return false;
    } finally {
      if (staging != null && await staging.exists()) {
        await staging.delete(recursive: true);
      }
      _busy = false;
    }
  }

  /// Whether the pack can decode [language].
  bool supportsLanguage(String language) => manifest.languages.contains(
    language.trim().toLowerCase().split(RegExp('[-_]')).first,
  );

  /// Removes the installed pack and forgets its digest.
  Future<void> deleteModel() async {
    final directory = await _packDirectory();
    if (await directory.exists()) await directory.delete(recursive: true);
    await (await _preferences()).remove(installedDigestKey);
    _verifiedPath = null;
    _emit(const ModelRepositoryState.notInstalled());
  }

  /// Installs an already-extracted pack from [sourceDirectory] by copying it
  /// into the fixed internal path, verifying every file on the way in.
  ///
  /// This exists solely for the debug-only pack picker
  /// (`lib/services/debug_model_picker.dart`). The user-chosen path is used
  /// exactly once, here, and is never persisted or handed to an engine — after
  /// this returns, the engine still reads [getModelPath].
  Future<bool> installFromDirectory(String sourceDirectory) async {
    if (_busy) return isModelReady();
    _busy = true;
    Directory? staging;
    try {
      var source = Directory(sourceDirectory);
      if (!await source.exists()) {
        throw const FileSystemException('Selected folder does not exist');
      }
      // Pickers often land inside `assets/`; normalise back to the pack root,
      // which is the directory holding config.json.
      if (!await File(p.join(source.path, 'config.json')).exists() &&
          await File(p.join(source.parent.path, 'config.json')).exists()) {
        source = source.parent;
      }

      final target = await _packDirectory();
      staging = Directory('${target.path}.staging');
      if (await staging.exists()) await staging.delete(recursive: true);
      await staging.create(recursive: true);

      for (final spec in manifest.files) {
        final origin = File(p.join(source.path, spec.relativePath));
        if (!await origin.exists()) {
          throw StateError('Selected folder is missing ${spec.relativePath}');
        }
        final destination = File(p.join(staging.path, spec.relativePath));
        await destination.parent.create(recursive: true);
        await origin.copy(destination.path);
        if (await _digestOf(destination) != spec.sha256) {
          throw StateError('Checksum mismatch for ${spec.relativePath}');
        }
      }

      await File(p.join(staging.path, 'pack.json')).writeAsString(
        const JsonEncoder.withIndent('  ').convert({
          'id': manifest.id,
          'version': manifest.version,
          'digest': manifest.digest,
          'languages': manifest.languages.toList()..sort(),
          'installed_at': DateTime.now().toUtc().toIso8601String(),
          'source': 'debug_picker',
        }),
      );

      if (await target.exists()) await target.delete(recursive: true);
      await target.parent.create(recursive: true);
      await staging.rename(target.path);
      staging = null;

      await (await _preferences()).setString(installedDigestKey, manifest.digest);
      return await refresh();
    } on Object catch (error) {
      _emit(ModelRepositoryState.failed('$error'));
      return false;
    } finally {
      if (staging != null && await staging.exists()) {
        await staging.delete(recursive: true);
      }
      _busy = false;
    }
  }

  Future<Directory> _packDirectory() async {
    final documents = _documentsOverride ?? await getApplicationDocumentsDirectory();
    return Directory(p.joinAll([documents.path, ...packDirectorySegments]));
  }

  Future<String> _digestOf(File file) async =>
      (await sha256.bind(file.openRead()).first).toString();

  void _emit(ModelRepositoryState next) {
    _state = next;
    if (!_states.isClosed) _states.add(next);
  }

  Future<void> dispose() => _states.close();
}

enum ModelRepositoryStatus { unknown, notInstalled, downloading, ready, failed }

/// What the settings surfaces render. The repository is the only producer.
class ModelRepositoryState {
  const ModelRepositoryState({
    required this.status,
    this.progress = 0,
    this.path,
    this.error,
    this.completedFiles = 0,
    this.totalFiles = 0,
  });

  const ModelRepositoryState.unknown() : this(status: ModelRepositoryStatus.unknown);

  const ModelRepositoryState.notInstalled()
    : this(status: ModelRepositoryStatus.notInstalled);

  const ModelRepositoryState.downloading({
    required double progress,
    required int completedFiles,
    required int totalFiles,
  }) : this(
         status: ModelRepositoryStatus.downloading,
         progress: progress,
         completedFiles: completedFiles,
         totalFiles: totalFiles,
       );

  const ModelRepositoryState.ready(String path)
    : this(status: ModelRepositoryStatus.ready, progress: 1, path: path);

  const ModelRepositoryState.failed(String error)
    : this(status: ModelRepositoryStatus.failed, error: error);

  final ModelRepositoryStatus status;
  final double progress;

  /// The verified pack path, or null. Read it through
  /// [ModelRepository.getModelPath]; this field is for display only.
  final String? path;

  final String? error;
  final int completedFiles;
  final int totalFiles;

  bool get isReady => status == ModelRepositoryStatus.ready && path != null;

  bool get isBusy => status == ModelRepositoryStatus.downloading;
}
