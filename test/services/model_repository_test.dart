import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:setu/services/model_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serves file bodies from a map instead of the network.
class _FakeDownloader implements ModelDownloader {
  _FakeDownloader(this.bodies);

  final Map<String, List<int>> bodies;
  final requested = <String>[];

  @override
  Future<void> download(
    Uri source,
    File destination, {
    required void Function(int chunkBytes) onChunk,
  }) async {
    requested.add(source.toString());
    final body = bodies[source.toString()];
    if (body == null) throw HttpException('404', uri: source);
    await destination.writeAsBytes(body);
    onChunk(body.length);
  }
}

void main() {
  const base = 'https://models.test/pack';

  late Directory documents;

  ModelManifest manifestFor(Map<String, List<int>> bodies) => ModelManifest(
    id: 'test-pack',
    version: '1',
    languages: const {'hi'},
    files: [
      for (final entry in bodies.entries)
        ModelFileSpec(
          entry.key,
          sha256.convert(entry.value).toString(),
          bytes: entry.value.length,
        ),
    ],
  );

  Map<String, List<int>> urlBodies(Map<String, List<int>> bodies) => {
    for (final entry in bodies.entries) '$base/${entry.key}': entry.value,
  };

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    documents = await Directory.systemTemp.createTemp('setu-model-repo-');
  });

  tearDown(() async {
    if (await documents.exists()) await documents.delete(recursive: true);
  });

  final files = <String, List<int>>{
    'config.json': [1, 2, 3],
    'assets/encoder.onnx': [4, 5, 6, 7],
    'assets/preprocessor.bin': [8, 9],
  };

  ModelRepository repositoryFor(
    ModelDownloader downloader, {
    ModelManifest? manifest,
  }) => ModelRepository(
    manifest: manifest ?? manifestFor(files),
    downloader: downloader,
    documentsDirectoryOverride: documents,
  );

  test('is not ready before anything is installed', () async {
    final repository = repositoryFor(_FakeDownloader(const {}));

    expect(await repository.refresh(), isFalse);
    expect(repository.isModelReady(), isFalse);
    expect(repository.getModelPath, throwsA(isA<ModelNotReadyException>()));
  });

  test('downloads, verifies, and installs at the fixed internal path', () async {
    final repository = repositoryFor(_FakeDownloader(urlBodies(files)));
    final progress = <double>[];

    final installed = await repository.downloadModel(
      base,
      onProgress: (update) => progress.add(update.fraction),
    );

    expect(installed, isTrue);
    expect(repository.isModelReady(), isTrue);
    expect(
      repository.getModelPath(),
      p.joinAll([documents.path, ...ModelRepository.packDirectorySegments]),
    );
    for (final relative in files.keys) {
      expect(
        await File(p.join(repository.getModelPath(), relative)).exists(),
        isTrue,
        reason: '$relative should have been installed',
      );
    }
    expect(await File(p.join(repository.getModelPath(), 'pack.json')).exists(), isTrue);
    expect(progress.last, 1.0);
  });

  test('a checksum mismatch aborts the install and leaves nothing behind', () async {
    final corrupt = Map<String, List<int>>.from(urlBodies(files))
      ..['$base/assets/encoder.onnx'] = [9, 9, 9, 9];
    final repository = repositoryFor(_FakeDownloader(corrupt));

    expect(await repository.downloadModel(base), isFalse);
    expect(repository.isModelReady(), isFalse);
    expect(repository.state.status, ModelRepositoryStatus.failed);
    expect(repository.state.error, contains('Checksum mismatch'));

    final packPath = p.joinAll([documents.path, ...ModelRepository.packDirectorySegments]);
    expect(await Directory(packPath).exists(), isFalse);
    expect(await Directory('$packPath.staging').exists(), isFalse);
  });

  test('a failed re-install leaves the previously installed pack untouched', () async {
    final repository = repositoryFor(_FakeDownloader(urlBodies(files)));
    expect(await repository.downloadModel(base), isTrue);
    final packPath = repository.getModelPath();

    // A second attempt against a host that 404s on the last file.
    final broken = Map<String, List<int>>.from(urlBodies(files))
      ..remove('$base/assets/preprocessor.bin');
    final second = repositoryFor(_FakeDownloader(broken));
    expect(await second.downloadModel(base), isFalse);

    // The original install is still on disk and still verifies.
    final third = repositoryFor(_FakeDownloader(const {}));
    expect(await third.refresh(), isTrue);
    expect(third.getModelPath(), packPath);
  });

  test('corrupting an installed file makes the pack not ready again', () async {
    final repository = repositoryFor(_FakeDownloader(urlBodies(files)));
    expect(await repository.downloadModel(base), isTrue);

    await File(p.join(repository.getModelPath(), 'assets/encoder.onnx'))
        .writeAsBytes([0, 0, 0, 0]);

    expect(await repository.refresh(), isFalse);
    expect(repository.isModelReady(), isFalse);
    expect(repository.state.status, ModelRepositoryStatus.failed);
  });

  test('a manifest change invalidates the installed pack', () async {
    final repository = repositoryFor(_FakeDownloader(urlBodies(files)));
    expect(await repository.downloadModel(base), isTrue);

    // Same files on disk, but this build expects a different manifest.
    final next = repositoryFor(
      _FakeDownloader(const {}),
      manifest: ModelManifest(
        id: 'test-pack',
        version: '2',
        languages: const {'hi'},
        files: manifestFor(files).files,
      ),
    );
    expect(await next.refresh(), isFalse);
  });

  test('installFromDirectory copies and verifies without keeping the source path', () async {
    final source = await Directory.systemTemp.createTemp('setu-local-pack-');
    addTearDown(() async {
      if (await source.exists()) await source.delete(recursive: true);
    });
    for (final entry in files.entries) {
      final file = File(p.join(source.path, entry.key));
      await file.parent.create(recursive: true);
      await file.writeAsBytes(entry.value);
    }

    final repository = repositoryFor(_FakeDownloader(const {}));
    expect(await repository.installFromDirectory(source.path), isTrue);

    // The engine path is the internal one, never the folder that was picked.
    expect(repository.getModelPath(), isNot(source.path));
    expect(
      repository.getModelPath(),
      p.joinAll([documents.path, ...ModelRepository.packDirectorySegments]),
    );

    // Deleting the source does not affect readiness: the files were copied.
    await source.delete(recursive: true);
    expect(await repository.refresh(), isTrue);
  });

  test('installFromDirectory rejects an incomplete folder', () async {
    final source = await Directory.systemTemp.createTemp('setu-partial-pack-');
    addTearDown(() async {
      if (await source.exists()) await source.delete(recursive: true);
    });
    await File(p.join(source.path, 'config.json')).writeAsBytes(files['config.json']!);

    final repository = repositoryFor(_FakeDownloader(const {}));
    expect(await repository.installFromDirectory(source.path), isFalse);
    expect(repository.isModelReady(), isFalse);
  });

  test('deleteModel removes the pack and forgets the digest', () async {
    final repository = repositoryFor(_FakeDownloader(urlBodies(files)));
    expect(await repository.downloadModel(base), isTrue);
    final packPath = repository.getModelPath();

    await repository.deleteModel();

    expect(repository.isModelReady(), isFalse);
    expect(await Directory(packPath).exists(), isFalse);
    expect(await repository.refresh(), isFalse);
  });

  test('supportsLanguage normalises regional subtags', () {
    final repository = repositoryFor(_FakeDownloader(const {}));
    expect(repository.supportsLanguage('hi'), isTrue);
    expect(repository.supportsLanguage('hi-IN'), isTrue);
    expect(repository.supportsLanguage('HI_in'), isTrue);
    expect(repository.supportsLanguage('ta'), isFalse);
  });
}
