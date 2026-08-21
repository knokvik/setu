import Foundation
import onnxruntime_objc
import os

/// On-device IndicConformer inference: log-mel -> Conformer encoder -> greedy CTC.
///
/// The Swift mirror of `android/.../asr/OnnxAsrEngine.kt`. Same pipeline, same
/// error codes, same decision to use greedy CTC rather than RNN-T (see the
/// Kotlin file for why).
///
/// Sessions are cached per pack path because building them costs seconds and
/// several hundred megabytes; `release()` drops them, and the plugin also drops
/// them on a memory warning.
final class OnnxAsrEngine {

  struct Transcript {
    let text: String
    let confidence: Double
  }

  // MARK: Memory budget
  //
  // ORT maps the weights and then allocates activations outside the Swift heap,
  // so `os_proc_available_memory()` -- the headroom before this process gets
  // jetsammed -- is the number that matters. Below the threshold the engine
  // refuses to load and reports `low_memory`, routing the worker to manual
  // entry. That is far better than the app being killed mid-assessment.
  private static let weightMemoryMultiplier = 1.15
  private static let memoryHeadroomBytes = 160 * 1024 * 1024
  private static let absoluteMinimumFreeBytes = 320 * 1024 * 1024

  private static let maxAudioSeconds = 45
  private static let minAudioSamples = 1600  // 100 ms at 16 kHz

  private static let lock = NSLock()
  private static var cached: OnnxAsrEngine?

  /// Returns the cached engine for `packPath`, building it on first use.
  static func acquire(packPath: String) throws -> OnnxAsrEngine {
    lock.lock()
    defer { lock.unlock() }
    if let existing = cached {
      if existing.packPath == packPath { return existing }
      cached = nil
    }
    let engine = try OnnxAsrEngine(packPath: packPath)
    cached = engine
    return engine
  }

  static func release() {
    lock.lock()
    defer { lock.unlock() }
    cached = nil
  }

  let modelVersion = "indicconformer-600m"

  private let packPath: String
  private let environment: ORTEnv
  private let encoder: ORTSession
  private let ctcDecoder: ORTSession
  private let preprocessor: LogMelPreprocessor
  private let vocabulary: [String: [String]]
  private let languageMasks: [String: [Int]]
  private let blankId: Int
  private let encoderInputNames: [String]
  /// Kept ordered: the encoder's first output is the one the CTC decoder wants,
  /// and a Set would not preserve that.
  private let encoderOutputNames: [String]
  private let ctcInputName: String
  private let ctcOutputName: String

  private init(packPath: String) throws {
    self.packPath = packPath
    let root = URL(fileURLWithPath: packPath)
    let encoderPath = root.appendingPathComponent("assets/encoder.onnx")
    let ctcPath = root.appendingPathComponent("assets/ctc_decoder.onnx")
    let vocabPath = root.appendingPathComponent("assets/vocab.json")
    let masksPath = root.appendingPathComponent("assets/language_masks.json")
    let configPath = root.appendingPathComponent("config.json")

    let manager = FileManager.default
    for url in [encoderPath, ctcPath, vocabPath, masksPath, configPath] {
      guard manager.fileExists(atPath: url.path) else {
        throw AsrEngineError(
          AsrError.modelNotReady,
          "Model pack is incomplete: \(url.lastPathComponent) is missing")
      }
    }

    let weightBytes = Self.fileSize(encoderPath) + Self.fileSize(ctcPath)
    try Self.requireMemory(forWeightBytes: weightBytes)

    preprocessor = try LogMelPreprocessor(packPath: packPath)

    guard
      let configData = try? Data(contentsOf: configPath),
      let config = try? JSONSerialization.jsonObject(with: configData) as? [String: Any]
    else {
      throw AsrEngineError(AsrError.modelNotReady, "config.json could not be parsed")
    }
    blankId = (config["BLANK_ID"] as? Int) ?? 256

    guard
      let vocabData = try? Data(contentsOf: vocabPath),
      let vocab = try? JSONSerialization.jsonObject(with: vocabData) as? [String: [String]]
    else {
      throw AsrEngineError(AsrError.modelNotReady, "vocab.json could not be parsed")
    }
    vocabulary = vocab

    guard
      let maskData = try? Data(contentsOf: masksPath),
      let masks = try? JSONSerialization.jsonObject(with: maskData) as? [String: [Bool]]
    else {
      throw AsrEngineError(AsrError.modelNotReady, "language_masks.json could not be parsed")
    }
    // Store the selected column indices, not the boolean vector: the decode
    // loop gathers 257 of 5633 columns per frame and should not re-scan a
    // 5633-element mask each time.
    languageMasks = masks.mapValues { mask in
      mask.enumerated().compactMap { $0.element ? $0.offset : nil }
    }

    do {
      environment = try ORTEnv(loggingLevel: .warning)
      let options = try ORTSessionOptions()
      try options.setGraphOptimizationLevel(.all)
      // Leave a core for the UI and the recorder.
      let threads = max(1, min(4, ProcessInfo.processInfo.activeProcessorCount - 1))
      try options.setIntraOpNumThreads(Int32(threads))
      encoder = try ORTSession(env: environment, modelPath: encoderPath.path, sessionOptions: options)
      ctcDecoder = try ORTSession(env: environment, modelPath: ctcPath.path, sessionOptions: options)
    } catch {
      throw AsrEngineError(
        AsrError.inferenceFailed,
        "Could not create an inference session: \(error.localizedDescription)")
    }

    // Read the graph's own names rather than hard-coding them, so a re-export
    // with different names fails loudly at load instead of silently at run.
    do {
      encoderInputNames = try encoder.inputNames()
      encoderOutputNames = try encoder.outputNames()
      guard let firstCtcInput = try ctcDecoder.inputNames().first,
            let firstCtcOutput = try ctcDecoder.outputNames().first
      else {
        throw AsrEngineError(AsrError.inferenceFailed, "The CTC decoder graph has no I/O")
      }
      ctcInputName = firstCtcInput
      ctcOutputName = firstCtcOutput
      guard encoderInputNames.count >= 2, !encoderOutputNames.isEmpty else {
        throw AsrEngineError(
          AsrError.inferenceFailed, "The encoder graph does not have the expected I/O")
      }
    } catch let error as AsrEngineError {
      throw error
    } catch {
      throw AsrEngineError(
        AsrError.inferenceFailed, "Could not read graph metadata: \(error.localizedDescription)")
    }
  }

  func supportsLanguage(_ language: String) -> Bool {
    vocabulary[language] != nil && languageMasks[language] != nil
  }

  /// Runs the full pipeline. Throws only `AsrEngineError`.
  func transcribe(audio: PcmAudio, language: String) throws -> Transcript {
    guard let tokens = vocabulary[language], let maskIndices = languageMasks[language] else {
      throw AsrEngineError(
        AsrError.unsupportedLanguage, "The pack has no vocabulary for '\(language)'")
    }
    guard audio.sampleRate == preprocessor.sampleRate else {
      throw AsrEngineError(
        AsrError.corruptAudio,
        "Expected \(preprocessor.sampleRate) Hz audio, got \(audio.sampleRate) Hz")
    }
    guard audio.samples.count >= Self.minAudioSamples else {
      throw AsrEngineError(AsrError.noSpeechDetected, "Recording is too short")
    }
    guard audio.samples.count <= Self.maxAudioSeconds * preprocessor.sampleRate else {
      throw AsrEngineError(AsrError.tooLong, "Recording exceeds \(Self.maxAudioSeconds)s")
    }

    let features = try preprocessor.process(audio.samples)

    do {
      let featureData = NSMutableData(
        bytes: features.values, length: features.values.count * MemoryLayout<Float>.size)
      let audioSignal = try ORTValue(
        tensorData: featureData,
        elementType: .float,
        shape: [1, NSNumber(value: features.nMels), NSNumber(value: features.frames)])

      var lengths: [Int64] = [Int64(features.frames)]
      let lengthData = NSMutableData(bytes: &lengths, length: MemoryLayout<Int64>.size)
      let lengthValue = try ORTValue(
        tensorData: lengthData, elementType: .int64, shape: [1])

      let encoded = try encoder.run(
        withInputs: [
          encoderInputNames[0]: audioSignal,
          encoderInputNames[1]: lengthValue,
        ],
        outputNames: Set(encoderOutputNames),
        runOptions: nil)

      // The encoder output goes straight into the decoder as an ORTValue.
      // Materialising a (1, 1024, T) tensor into a Swift array first would
      // double peak memory for no benefit.
      guard let encoderOutput = encoded[encoderOutputNames[0]] else {
        throw AsrEngineError(AsrError.inferenceFailed, "The encoder produced no output")
      }

      let decoded = try ctcDecoder.run(
        withInputs: [ctcInputName: encoderOutput],
        outputNames: [ctcOutputName],
        runOptions: nil)
      guard let logits = decoded[ctcOutputName] else {
        throw AsrEngineError(AsrError.inferenceFailed, "The CTC decoder produced no output")
      }

      return try greedyCtcDecode(logits, maskIndices: maskIndices, tokens: tokens)
    } catch let error as AsrEngineError {
      throw error
    } catch {
      throw AsrEngineError(
        AsrError.inferenceFailed, "Inference failed: \(error.localizedDescription)")
    }
  }

  /// Greedy CTC over the language-masked vocabulary.
  ///
  /// The decoder emits scores over the union vocabulary of all 22 languages;
  /// `language_masks.json` selects the 257 columns belonging to one script.
  /// Renormalising over just those columns is what makes the confidence
  /// meaningful -- against the full union it would be uniformly low and the
  /// confidence bands that gate the draft would never fire.
  private func greedyCtcDecode(
    _ logits: ORTValue, maskIndices: [Int], tokens: [String]
  ) throws -> Transcript {
    let info = try logits.tensorTypeAndShapeInfo()
    let shape = info.shape.map { $0.intValue }
    guard shape.count == 3 else {
      throw AsrEngineError(AsrError.inferenceFailed, "Unexpected logits rank \(shape.count)")
    }
    let frames = shape[1]
    let vocabSize = shape[2]
    let data = try logits.tensorData() as Data

    var text = ""
    var probabilitySum = 0.0
    var emitted = 0
    var previous = -1
    var masked = [Float](repeating: 0, count: maskIndices.count)
    let blank = blankId

    data.withUnsafeBytes { raw in
      let values = raw.bindMemory(to: Float.self)
      for t in 0..<frames {
        let base = t * vocabSize
        var best = 0
        var bestValue = -Float.infinity
        for (index, column) in maskIndices.enumerated() {
          let value = values[base + column]
          masked[index] = value
          if value > bestValue {
            bestValue = value
            best = index
          }
        }

        // Standard CTC collapse: emit on a change of symbol, skip blanks.
        if best != previous && best != blank {
          if best < tokens.count { text += tokens[best] }
          probabilitySum += Self.softmaxPeak(masked, peak: bestValue)
          emitted += 1
        }
        previous = best
      }
    }

    guard emitted > 0 else {
      throw AsrEngineError(AsrError.noSpeechDetected, "No tokens were emitted")
    }

    // SentencePiece marks word starts with U+2581 LOWER ONE EIGHTH BLOCK.
    let cleaned = text.replacingOccurrences(of: "\u{2581}", with: " ")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard !cleaned.isEmpty else {
      throw AsrEngineError(AsrError.noSpeechDetected, "Decoded to an empty string")
    }
    return Transcript(
      text: cleaned, confidence: min(max(probabilitySum / Double(emitted), 0), 1))
  }

  /// `softmax(values)[argmax]`, evaluated in the log domain for stability.
  private static func softmaxPeak(_ values: [Float], peak: Float) -> Double {
    var sum = 0.0
    for value in values { sum += exp(Double(value - peak)) }
    return exp(-log(sum))
  }

  private static func fileSize(_ url: URL) -> Int {
    let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
    return (attributes?[.size] as? NSNumber)?.intValue ?? 0
  }

  private static func requireMemory(forWeightBytes weightBytes: Int) throws {
    let needed = max(
      Int(Double(weightBytes) * weightMemoryMultiplier) + memoryHeadroomBytes,
      absoluteMinimumFreeBytes)
    let available: Int
    if #available(iOS 13.0, *) {
      available = Int(os_proc_available_memory())
    } else {
      available = Int(ProcessInfo.processInfo.physicalMemory / 4)
    }
    // A zero reading means the API is unavailable rather than that memory is
    // exhausted; do not block on it.
    guard available == 0 || available >= needed else {
      throw AsrEngineError(
        AsrError.lowMemory,
        "Need \(needed / (1024 * 1024)) MB free, have \(available / (1024 * 1024)) MB")
    }
  }
}
