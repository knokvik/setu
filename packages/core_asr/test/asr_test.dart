import 'package:core_asr/core_asr.dart';
import 'package:test/test.dart';

AsrResult _result(double confidence, {String text = 'बच्चे को बुखार है'}) =>
    AsrResult(text: text, confidence: confidence, languageDetected: 'hi', durationMs: 1200);

void main() {
  group('NullAsrEngine — proves the manual path never needs speech', () {
    test('always reports unavailable, never a weak transcript', () async {
      const engine = NullAsrEngine();
      final result = await engine.transcribe(pcm: [1, 2, 3], sampleRate: 16000, language: 'hi');

      expect(result.engineError, AsrError.unavailable);
      expect(result.text, isEmpty);
      expect(result.confidence, 0);
    });

    test('routes to manual fallback (§8.3)', () async {
      const engine = NullAsrEngine();
      final result = await engine.transcribe(pcm: const [], sampleRate: 16000, language: 'hi');
      expect(AsrConfidencePolicy.route(result), AsrRoute.manualFallback);
    });
  });

  group('§8.3 confidence policy', () {
    test('at or above 0.75 the draft is shown normally', () {
      expect(AsrConfidencePolicy.route(_result(0.75)), AsrRoute.showDraft);
      expect(AsrConfidencePolicy.route(_result(0.99)), AsrRoute.showDraft);
    });

    test('between 0.50 and 0.75 the draft is shown with caution and pre-expanded', () {
      final route = AsrConfidencePolicy.route(_result(0.60));
      expect(route, AsrRoute.showDraftWithCaution);
      expect(AsrConfidencePolicy.shouldPreExpandFields(route), isTrue);
    });

    test('below 0.50 no draft is shown at all', () {
      expect(AsrConfidencePolicy.route(_result(0.49)), AsrRoute.manualFallback);
      expect(AsrConfidencePolicy.route(_result(0.0)), AsrRoute.manualFallback);
    });

    test('empty text falls back even at perfect confidence', () {
      expect(AsrConfidencePolicy.route(_result(1.0, text: '   ')), AsrRoute.manualFallback);
    });

    test('an engine error always falls back, whatever the confidence says', () {
      const errored = AsrResult(
        text: 'something',
        confidence: 0.95,
        languageDetected: 'hi',
        durationMs: 10,
        engineError: AsrError.inferenceFailed,
      );
      expect(AsrConfidencePolicy.route(errored), AsrRoute.manualFallback);
    });

    test('thresholds are configuration, not hardcoded logic', () {
      const strict = AsrConfidenceThresholds(high: 0.9, floor: 0.8);
      expect(AsrConfidencePolicy.route(_result(0.85), thresholds: strict), AsrRoute.showDraftWithCaution);
      expect(AsrConfidencePolicy.route(_result(0.75), thresholds: strict), AsrRoute.manualFallback);
    });

    test('thresholds round-trip through configuration', () {
      final restored = AsrConfidenceThresholds.fromJson(const {'high': 0.8, 'floor': 0.6});
      expect(restored.high, 0.8);
      expect(restored.floor, 0.6);
      expect(AsrConfidenceThresholds.fromJson(null).high, 0.75);
    });

    test('a floor above the high threshold is rejected at construction', () {
      expect(() => AsrConfidenceThresholds(high: 0.4, floor: 0.9), throwsA(isA<AssertionError>()));
    });
  });

  group('FakeAsrEngine', () {
    test('returns the fixture for the requested language', () async {
      final engine = FakeAsrEngine(fixtures: {
        'mr': _result(0.82, text: 'मुलाला तीन दिवसांपासून ताप आहे'),
      });
      final result = await engine.transcribe(pcm: [1], sampleRate: 16000, language: 'mr-IN');

      expect(result.text, contains('ताप'));
      expect(result.confidence, 0.82);
      expect(result.modelVersion, 'fake-1.0.0');
    });

    test('records what it was asked to transcribe', () async {
      final engine = FakeAsrEngine(defaultResult: _result(0.9));
      await engine.transcribe(pcm: List.filled(16000, 0), sampleRate: 16000, language: 'hi');

      expect(engine.calls, hasLength(1));
      expect(engine.calls.single.samples, 16000);
      expect(engine.calls.single.sampleRate, 16000);
    });

    test('empty audio reports no speech rather than an empty transcript', () async {
      final engine = FakeAsrEngine(defaultResult: _result(0.9));
      final result = await engine.transcribe(pcm: const [], sampleRate: 16000, language: 'hi');
      expect(result.engineError, AsrError.noSpeechDetected);
    });

    test('an unsupported language is reported, not silently transcribed', () async {
      final engine = FakeAsrEngine(defaultResult: _result(0.9), supportedLanguages: const {'hi'});
      final result = await engine.transcribe(pcm: [1], sampleRate: 16000, language: 'ta');
      expect(result.engineError, AsrError.unsupportedLanguage);
    });

    test('a missing fixture is an inference failure, not a blank success', () async {
      final engine = FakeAsrEngine();
      final result = await engine.transcribe(pcm: [1], sampleRate: 16000, language: 'hi');
      expect(result.engineError, AsrError.inferenceFailed);
      expect(AsrConfidencePolicy.route(result), AsrRoute.manualFallback);
    });
  });

  group('result serialisation', () {
    test('carries the model version for SI-9 traceability', () {
      const result = AsrResult(
        text: 'x',
        confidence: 0.8,
        languageDetected: 'hi',
        durationMs: 100,
        modelVersion: 'indicconformer-hi-v1',
      );
      expect(result.toJson()['model_version'], 'indicconformer-hi-v1');
      expect(result.toJson()['engine_error'], isNull);
    });
  });
}
