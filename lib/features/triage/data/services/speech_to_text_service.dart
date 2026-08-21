abstract class SpeechToTextService {
  Future<String> transcribe(String audioFilePath, {String language = 'hi'});
}

/// Testable placeholder for the future AI4Bharat IndicConformer ONNX model.
class MockSpeechToTextService implements SpeechToTextService {
  const MockSpeechToTextService();

  @override
  Future<String> transcribe(String audioFilePath, {String language = 'hi'}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return language == 'mr'
        ? 'मुलाला ताप आहे आणि श्वास जलद चालू आहे'
        : 'बच्चे को बुखार है और सांस तेज चल रही है';
  }
}

/// Contract for an ONNX-backed implementation. The model assets belong in
/// assets/models/ and vocabulary files in assets/vocab/.
class OnnxSpeechToTextService implements SpeechToTextService {
  OnnxSpeechToTextService({required this.modelAssetPath, required this.vocabAssetPath});

  final String modelAssetPath;
  final String vocabAssetPath;

  @override
  Future<String> transcribe(String audioFilePath, {String language = 'hi'}) async {
    // TODO(asr): Load the language-specific IndicConformer/ONNX session once,
    // validate its checksum, run feature extraction, then decode with vocab.
    // Keep this call fully local and preserve the transcript as a draft until
    // the ASHA confirms it in the Human Gate screen.
    throw UnimplementedError('Load $modelAssetPath and $vocabAssetPath with an ONNX Runtime plugin.');
  }
}
