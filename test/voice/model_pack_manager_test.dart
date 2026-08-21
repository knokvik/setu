import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../lib/features/voice/data/model_pack_manager.dart';
import '../../lib/features/voice/domain/voice_models.dart';

class _FakeDownloader implements ModelPackDownloader {
  _FakeDownloader(this.bytes);

  final List<int> bytes;

  @override
  Future<void> download(
    Uri source,
    File destination, {
    required void Function(int receivedBytes, int? totalBytes) onProgress,
  }) async {
    await destination.writeAsBytes(bytes);
    onProgress(bytes.length, bytes.length);
  }
}

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('setu-model-pack-test-');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('downloads, verifies, and atomically exposes a ready pack', () async {
    final bytes = <int>[1, 2, 3, 4];
    final manifest = ModelPackManifest(
      id: 'test-pack',
      version: '1',
      languages: const {'hi'},
      files: [
        ModelPackFileSpec(
          relativePath: 'assets/model.onnx',
          url: Uri.parse('https://example.test/model.onnx'),
          sha256: sha256.convert(bytes).toString(),
        ),
      ],
    );
    final manager = ModelPackManager(
      manifest: manifest,
      downloader: _FakeDownloader(bytes),
      storageRoot: root,
    );

    await manager.install();

    expect(manager.state.status, ModelPackStatus.ready);
    expect(manager.state.packPath, isNotNull);
    expect(await manager.filePath('assets/model.onnx'), isNotNull);
    expect(await File('${manager.state.packPath}/pack.json').exists(), isTrue);
    await manager.dispose();
  });

  test('checksum failure never exposes a ready pack', () async {
    final manifest = ModelPackManifest(
      id: 'test-pack',
      version: '1',
      languages: const {'hi'},
      files: [
        ModelPackFileSpec(
          relativePath: 'assets/model.onnx',
          url: Uri.parse('https://example.test/model.onnx'),
          sha256: 'wrong',
        ),
      ],
    );
    final manager = ModelPackManager(
      manifest: manifest,
      downloader: _FakeDownloader(const [1, 2, 3]),
      storageRoot: root,
    );

    await manager.install();

    expect(manager.state.status, ModelPackStatus.failed);
    expect(manager.state.packPath, isNull);
    await manager.dispose();
  });
}
