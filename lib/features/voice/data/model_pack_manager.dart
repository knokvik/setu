import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/voice_models.dart';

/// Injectable downloader boundary. Tests can use a local file-backed
/// implementation without touching the network.
abstract interface class ModelPackDownloader {
  Future<void> download(
    Uri source,
    File destination, {
    required void Function(int receivedBytes, int? totalBytes) onProgress,
  });
}

/// Streaming HTTP downloader. It never buffers an ONNX file in memory.
class HttpModelPackDownloader implements ModelPackDownloader {
  const HttpModelPackDownloader();

  @override
  Future<void> download(
    Uri source,
    File destination, {
    required void Function(int receivedBytes, int? totalBytes) onProgress,
  }) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(source);
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Model pack download returned HTTP ${response.statusCode}',
          uri: source,
        );
      }

      final sink = destination.openWrite();
      var received = 0;
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          onProgress(received, response.contentLength < 0 ? null : response.contentLength);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }
    } finally {
      client.close(force: true);
    }
  }
}

/// Owns the external IndicConformer lifecycle.
///
/// A pack is READY only after every file has been streamed to a staging
/// directory, SHA-256 verified, and atomically promoted to the installed
/// directory. There is no Flutter asset reference to an ONNX file.
class ModelPackManager {
  ModelPackManager({
    required this.manifest,
    ModelPackDownloader? downloader,
    Directory? storageRoot,
    SharedPreferences? preferences,
  }) : _downloader = downloader ?? const HttpModelPackDownloader(),
       _storageRoot = storageRoot,
       _preferences = preferences;

  final ModelPackManifest manifest;
  final ModelPackDownloader _downloader;
  Directory? _storageRoot;
  final SharedPreferences? _preferences;
  ModelPackState _state = const ModelPackState.notInstalled();
  final _stateController = StreamController<ModelPackState>.broadcast();
  bool _busy = false;

  ModelPackState get state => _state;
  Stream<ModelPackState> get states => _stateController.stream;

  static const externalPackPathKey = 'setu_external_voice_pack_path';

  bool supportsLanguage(String language) =>
      _state.isReady && manifest.languages.contains(language.split(RegExp('[-_]')).first.toLowerCase());

  Future<Directory> _root() async =>
      _storageRoot ??= Directory(
        path.join((await getApplicationSupportDirectory()).path, 'voice_packs'),
      );

  Future<Directory> _installedDirectory() async => Directory(
    path.join((await _root()).path, manifest.fingerprint),
  );

  Future<void> initialize() async {
    final externalPath = _preferences?.getString(externalPackPathKey);
    if (externalPath != null && externalPath.trim().isNotEmpty) {
      final external = await _validateExternalDirectory(externalPath.trim());
      if (external != null) {
        _setState(ModelPackState(status: ModelPackStatus.ready, packPath: external));
      } else {
        _setState(const ModelPackState(
          status: ModelPackStatus.failed,
          error: 'Selected voice model is incomplete or has an invalid checksum.',
        ));
      }
      return;
    }

    final installed = await _installedDirectory();
    final marker = File(path.join(installed.path, 'pack.json'));
    if (!await marker.exists()) {
      _setState(const ModelPackState.notInstalled());
      return;
    }

    try {
      final metadata = jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
      if (metadata['id'] != manifest.id || metadata['version'] != manifest.version) {
        _setState(const ModelPackState.notInstalled());
        return;
      }
      for (final file in manifest.files) {
        final installedFile = File(path.join(installed.path, file.relativePath));
        if (!await installedFile.exists() || await _sha256(installedFile) != file.sha256) {
          _setState(const ModelPackState.notInstalled());
          return;
        }
      }
      _setState(ModelPackState(status: ModelPackStatus.ready, packPath: installed.path));
    } on Object catch (error) {
      _setState(ModelPackState(status: ModelPackStatus.failed, error: '$error'));
    }
  }

  Future<void> install() async {
    if (_busy) return;
    _busy = true;
    Directory? staging;
    try {
      final root = await _root();
      staging = Directory(path.join(root.path, '.${manifest.fingerprint}.staging'));
      final installed = await _installedDirectory();
      if (await staging!.exists()) await staging!.delete(recursive: true);
      await staging!.create(recursive: true);
      _setState(ModelPackState(
        status: ModelPackStatus.downloading,
        progress: 0,
        totalFiles: manifest.files.length,
      ));

      for (var index = 0; index < manifest.files.length; index++) {
        final spec = manifest.files[index];
        final destination = File(path.join(staging!.path, spec.relativePath));
        await destination.parent.create(recursive: true);
        await _downloader.download(
          spec.url,
          destination,
          onProgress: (received, total) {
            final fileProgress = total == null || total == 0 ? 0.0 : received / total;
            _setState(ModelPackState(
              status: ModelPackStatus.downloading,
              progress: ((index + fileProgress) / manifest.files.length).clamp(0, 1),
              completedFiles: index,
              totalFiles: manifest.files.length,
            ));
          },
        );
        final actual = await _sha256(destination);
        if (actual != spec.sha256) {
          throw StateError('Checksum mismatch for ${spec.relativePath}');
        }
        _setState(ModelPackState(
          status: ModelPackStatus.downloading,
          progress: (index + 1) / manifest.files.length,
          completedFiles: index + 1,
          totalFiles: manifest.files.length,
        ));
      }

      await File(path.join(staging!.path, 'pack.json')).writeAsString(
        jsonEncode({
          'id': manifest.id,
          'version': manifest.version,
          'languages': manifest.languages.toList()..sort(),
          'files': [
            for (final file in manifest.files)
              {'path': file.relativePath, 'sha256': file.sha256},
          ],
        }),
      );
      if (await installed.exists()) await installed.delete(recursive: true);
      await staging!.rename(installed.path);
      _setState(ModelPackState(
        status: ModelPackStatus.ready,
        packPath: installed.path,
        progress: 1,
        completedFiles: manifest.files.length,
        totalFiles: manifest.files.length,
      ));
    } on Object catch (error) {
      if (staging != null && await staging.exists()) await staging.delete(recursive: true);
      _setState(ModelPackState(status: ModelPackStatus.failed, error: '$error'));
    } finally {
      _busy = false;
    }
  }

  Future<void> retry() => install();

  Future<String?> filePath(String relativePath) async {
    if (!_state.isReady) return null;
    final file = File(path.join(_state.packPath!, relativePath));
    return await file.exists() ? file.path : null;
  }

  /// Registers an already-downloaded model directory without copying its large
  /// ONNX files into the app. The folder must contain the files from the
  /// manifest and each file is verified before it becomes READY.
  Future<bool> setExternalPackPath(String rawPath) async {
    final selected = rawPath.trim();
    if (selected.isEmpty) return false;
    final validated = await _validateExternalDirectory(selected);
    if (validated == null) {
      await _preferences?.remove(externalPackPathKey);
      _setState(const ModelPackState(
        status: ModelPackStatus.failed,
        error: 'Model folder is incomplete or has an invalid checksum.',
      ));
      return false;
    }
    await _preferences?.setString(externalPackPathKey, validated);
    _setState(ModelPackState(status: ModelPackStatus.ready, packPath: validated, progress: 1));
    return true;
  }

  Future<void> clearExternalPackPath() async {
    await _preferences?.remove(externalPackPathKey);
    await initialize();
  }

  Future<void> removeInstalledPack() async {
    await clearExternalPackPath();
    final installed = await _installedDirectory();
    if (await installed.exists()) await installed.delete(recursive: true);
    _setState(const ModelPackState.notInstalled());
  }

  Future<String?> _validateExternalDirectory(String rawPath) async {
    var directory = Directory(rawPath);
    if (!await directory.exists()) return null;
    // Desktop pickers sometimes land inside `assets/`. Normalize that choice
    // back to the pack root because config.json lives beside the assets dir.
    if (!await File(path.join(directory.path, 'config.json')).exists() &&
        await File(path.join(directory.path, 'encoder.onnx')).exists()) {
      final parent = directory.parent;
      if (await File(path.join(parent.path, 'config.json')).exists()) {
        directory = parent;
      }
    }
    for (final spec in manifest.files) {
      final file = File(path.join(directory.path, spec.relativePath));
      if (!await file.exists() || await _sha256(file) != spec.sha256) return null;
    }
    return directory.path;
  }

  Future<String> _sha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  void _setState(ModelPackState next) {
    _state = next;
    if (!_stateController.isClosed) _stateController.add(next);
  }

  Future<void> dispose() => _stateController.close();
}

/// Hindi-first pack catalog. URLs are external and can be replaced by a
/// deployment-specific mirror with `SETU_ASR_PACK_BASE_URL` at build time.
abstract final class IndicConformerPackCatalog {
  static const _defaultBase =
      'https://huggingface.co/yashwork-byte/indic-conformer-600m-int8-onnx/resolve/main';

  static ModelPackManifest hindi({String? baseUrl}) {
    final base = (baseUrl ?? const String.fromEnvironment(
      'SETU_ASR_PACK_BASE_URL',
      defaultValue: _defaultBase,
    )).replaceFirst(RegExp(r'/$'), '');
    ModelPackFileSpec file(String name, String checksum) => ModelPackFileSpec(
      relativePath: 'assets/$name',
      url: Uri.parse('$base/assets/$name'),
      sha256: checksum,
    );
    ModelPackFileSpec rootFile(String name, String checksum) => ModelPackFileSpec(
      relativePath: name,
      url: Uri.parse('$base/$name'),
      sha256: checksum,
    );

    return ModelPackManifest(
      id: 'indicconformer-600m-int8',
      version: '1.0.0',
      languages: const {'hi'},
      files: [
        file('encoder.onnx', '2c6804fa6bc7c8b7326f0aefa78fd26699412032d882a898542f95a51b52dfa0'),
        file('rnnt_decoder.onnx', 'e16e1c9db75c3b42dad4b8b791ff257f1866f1d01947c133c230ffded1f6115a'),
        file('ctc_decoder.onnx', '9b79abea81daf271e77fcc0e24c9fb76f79e50323d771e1bb6049c972c18f6ea'),
        file('joint_enc.onnx', '123a28f8442b30241a871f2a34f71f6273653df153ffe40e6cfdecd14aad34b0'),
        file('joint_pred.onnx', '54ce89785b9241475662646c2f1ca10e1e627e79661bcb2b80ede8a733495788'),
        file('joint_post_net_hi.onnx', 'fe7ef3a9a0835d9b265d315bf34214cd083e644bd891c0ae8ae0bdfe7cf2f7be'),
        file('preprocessor.ts', '57d5f9decd0185e1ae4c3e5ac7dbee1f7a3c25936c9e950db1faa81188693101'),
        file('vocab.json', 'eda380b3ba4507cb0850b6d0666298babe07eaf3f299b2d08f91db4b491a59bf'),
        rootFile('config.json', 'e73ac7c3bb85d735b4de38dc275c5f99cfa13824d89a9bb7767824ffb441f4c9'),
        file('language_masks.json', 'de02a9384ef897b7f97cd416d7f27238e0cb9bf252c56e4a34db562eccf75a63'),
      ],
    );
  }
}
