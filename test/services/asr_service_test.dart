import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/triage/data/services/speech_to_text_service.dart';
import 'package:setu/services/asr_service.dart';
import 'package:setu/services/asr_service_factory.dart';
import 'package:setu/services/mock_speech_to_text_service.dart';
import 'package:setu/services/model_repository.dart';
import 'package:setu/services/onnx_speech_to_text_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAsrService implements AsrService {
  _StubAsrService(this.result);

  final AsrResult result;
  int calls = 0;

  @override
  Future<AsrResult> transcribe(String audioPath, {required String language}) async {
    calls++;
    return result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AsrResult', () {
    test('a failure carries no text or confidence', () {
      const result = AsrResult.failure(
        error: AsrErrorCode.lowMemory,
        language: 'hi',
      );
      expect(result.text, isEmpty);
      expect(result.confidence, 0);
      expect(result.hasError, isTrue);
      expect(result.isUsable, isFalse);
    });

    test('fromWire maps every native error string', () {
      for (final code in AsrErrorCode.values) {
        final result = AsrResult.fromWire(
          {'error': code.wireName, 'text': 'ignored', 'confidence': 0.9},
          requestedLanguage: 'hi',
        );
        expect(result.error, code);
        expect(result.text, isEmpty, reason: 'a failure must not carry text');
        expect(result.confidence, 0);
      }
    });

    test('fromWire treats an unrecognised error as a failure, not a success', () {
      final result = AsrResult.fromWire(
        {'error': 'something_new', 'text': 'partial'},
        requestedLanguage: 'hi',
      );
      expect(result.error, AsrErrorCode.inferenceFailed);
    });

    test('fromWire falls back to the requested language and clamps confidence', () {
      final result = AsrResult.fromWire(
        {'text': 'ठीक है', 'confidence': 1.4},
        requestedLanguage: 'mr',
      );
      expect(result.language, 'mr');
      expect(result.confidence, 1.0);
      expect(result.isUsable, isTrue);
    });
  });

  test('normaliseAsrLanguage strips region and case', () {
    expect(normaliseAsrLanguage('hi-IN'), 'hi');
    expect(normaliseAsrLanguage('HI_in'), 'hi');
    expect(normaliseAsrLanguage(' mr '), 'mr');
  });

  group('MockSpeechToTextService', () {
    test('returns a usable transcript per language', () async {
      const service = MockSpeechToTextService(latency: Duration.zero);
      final hindi = await service.transcribe('/tmp/a.wav', language: 'hi-IN');
      expect(hindi.isUsable, isTrue);
      expect(hindi.language, 'hi');

      final marathi = await service.transcribe('/tmp/a.wav', language: 'mr');
      expect(marathi.text, isNot(hindi.text));
    });

    test('can be forced to fail, so the fallback path is testable', () async {
      const service = MockSpeechToTextService(
        latency: Duration.zero,
        forcedError: AsrErrorCode.lowMemory,
      );
      final result = await service.transcribe('/tmp/a.wav', language: 'hi');
      expect(result.error, AsrErrorCode.lowMemory);
      expect(result.isUsable, isFalse);
    });
  });

  group('OnnxSpeechToTextService', () {
    late List<MethodCall> calls;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      calls = [];
    });

    void stubChannel(Map<String, Object?>? response) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel(OnnxSpeechToTextService.channelName),
        (call) async {
          calls.add(call);
          return response;
        },
      );
    }

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel(OnnxSpeechToTextService.channelName),
        null,
      );
    });

    test('does not call the channel when the pack is not ready', () async {
      stubChannel({'text': 'unexpected', 'confidence': 0.9});
      final documents = await Directory.systemTemp.createTemp('setu-onnx-');
      addTearDown(() async => documents.delete(recursive: true));

      final repository = ModelRepository(documentsDirectoryOverride: documents);
      await repository.refresh();

      final service = OnnxSpeechToTextService(modelRepository: repository);
      final result = await service.transcribe('/tmp/a.wav', language: 'hi');

      expect(result.error, AsrErrorCode.modelNotReady);
      expect(calls, isEmpty, reason: 'a missing pack must never reach native code');
    });

    test('reports unavailable rather than throwing when no engine is registered', () async {
      // No mock handler at all: MissingPluginException, as on desktop or a
      // build without the native plugin.
      final documents = await Directory.systemTemp.createTemp('setu-onnx-');
      addTearDown(() async => documents.delete(recursive: true));
      final repository = ModelRepository(documentsDirectoryOverride: documents);
      await repository.refresh();

      final service = OnnxSpeechToTextService(modelRepository: repository);
      final result = await service.transcribe('/tmp/a.wav', language: 'hi');
      expect(result.hasError, isTrue);
    });

    test('rejects a language the pack cannot decode', () async {
      stubChannel({'text': 'unexpected', 'confidence': 0.9});
      final documents = await Directory.systemTemp.createTemp('setu-onnx-');
      addTearDown(() async => documents.delete(recursive: true));

      final repository = ModelRepository(documentsDirectoryOverride: documents);
      final service = OnnxSpeechToTextService(modelRepository: repository);

      final result = await service.transcribe('/tmp/a.wav', language: 'ta');
      expect(result.error, isNotNull);
      expect(calls, isEmpty);
    });
  });

  group('AsrSpeechToTextService', () {
    test('propagates the engine error code to the capture screen', () async {
      final stub = _StubAsrService(
        const AsrResult.failure(error: AsrErrorCode.lowMemory, language: 'hi'),
      );
      final draft = await AsrSpeechToTextService(stub).transcribeDraft('/tmp/a.wav');

      expect(draft.error, AsrErrorCode.lowMemory);
      expect(draft.isUsable, isFalse);
      expect(draft.text, isEmpty);
    });

    test('drops a transcript below the confidence floor entirely', () async {
      final stub = _StubAsrService(
        const AsrResult(text: 'maybe fever', confidence: 0.2, language: 'hi'),
      );
      final draft = await AsrSpeechToTextService(stub).transcribeDraft('/tmp/a.wav');

      expect(draft.isUsable, isFalse);
      expect(draft.text, isEmpty, reason: 'a blank draft beats a bad one');
      expect(draft.error, AsrErrorCode.noSpeechDetected);
    });

    test('passes a confident transcript through', () async {
      final stub = _StubAsrService(
        const AsrResult(text: 'बुखार है', confidence: 0.9, language: 'hi'),
      );
      final draft = await AsrSpeechToTextService(stub).transcribeDraft('/tmp/a.wav');

      expect(draft.isUsable, isTrue);
      expect(draft.text, 'बुखार है');
      expect(draft.confidence, 0.9);
    });

    test('never retries a failed call', () async {
      final stub = _StubAsrService(
        const AsrResult.failure(error: AsrErrorCode.inferenceFailed, language: 'hi'),
      );
      await AsrSpeechToTextService(stub).transcribeDraft('/tmp/a.wav');
      expect(stub.calls, 1);
    });
  });

  group('AsrServiceFactory', () {
    test('defaults to the mock engine outside release builds', () async {
      SharedPreferences.setMockInitialValues({});
      final documents = await Directory.systemTemp.createTemp('setu-factory-');
      addTearDown(() async => documents.delete(recursive: true));

      final service = AsrServiceFactory.create(
        modelRepository: ModelRepository(documentsDirectoryOverride: documents),
      );

      // This assertion is the debug/profile contract. The release contract --
      // always OnnxSpeechToTextService, regardless of the dart-define -- is
      // enforced by `kReleaseMode` inside the factory and cannot be observed
      // from a test binary, which never runs in release mode.
      expect(kReleaseMode, isFalse);
      expect(service, isA<MockSpeechToTextService>());
      expect(AsrServiceFactory.resolveBackend(), AsrBackend.mock);
    });
  });
}
