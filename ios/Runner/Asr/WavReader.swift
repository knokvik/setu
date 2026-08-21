import Foundation

/// Decoded mono PCM, scaled to the [-1, 1) range the preprocessor expects.
struct PcmAudio {
  let samples: [Float]
  let sampleRate: Int

  var durationMs: Int {
    sampleRate <= 0 ? 0 : Int(Double(samples.count) * 1000.0 / Double(sampleRate))
  }
}

/// Minimal RIFF/WAVE reader for the recorder contract: 16-bit PCM, mono.
///
/// Deliberately not a general decoder. The recorder writes exactly one format,
/// and accepting more here would mean accepting formats the model was never
/// calibrated for -- a silently degraded transcript is worse than a clean
/// `corrupt_audio` and a manual-entry prompt.
enum WavReader {

  private static let maxSamples = 16000 * 120  // 2 minutes at 16 kHz

  static func read(path: String) throws -> PcmAudio {
    guard let data = FileManager.default.contents(atPath: path), data.count >= 44 else {
      throw AsrEngineError(AsrError.corruptAudio, "Not a readable WAV file: \(path)")
    }
    return try decode(data)
  }

  static func decode(_ data: Data) throws -> PcmAudio {
    guard ascii(data, 0, 4) == "RIFF", ascii(data, 8, 4) == "WAVE" else {
      throw AsrEngineError(AsrError.corruptAudio, "Missing RIFF/WAVE header")
    }

    var offset = 12
    var sampleRate = 0
    var channels = 0
    var bitsPerSample = 0
    var formatTag = 0
    var dataRange: Range<Int>?

    while offset + 8 <= data.count {
      let id = ascii(data, offset, 4)
      let size = Int(uint32(data, offset + 4))
      let body = offset + 8
      guard size >= 0, body <= data.count else { break }
      let end = min(body + size, data.count)

      if id == "fmt ", size >= 16 {
        formatTag = Int(uint16(data, body))
        channels = Int(uint16(data, body + 2))
        sampleRate = Int(uint32(data, body + 4))
        bitsPerSample = Int(uint16(data, body + 14))
      } else if id == "data" {
        dataRange = body..<end
      }

      // Chunks are word-aligned.
      let next = body + size + (size % 2)
      if next <= offset { break }
      offset = next
    }

    guard formatTag == 1 else {
      throw AsrEngineError(AsrError.corruptAudio, "WAV is not uncompressed PCM")
    }
    guard channels == 1 else {
      throw AsrEngineError(AsrError.corruptAudio, "Expected mono audio, got \(channels) channels")
    }
    guard bitsPerSample == 16 else {
      throw AsrEngineError(AsrError.corruptAudio, "Expected 16-bit PCM, got \(bitsPerSample)")
    }
    guard let range = dataRange, range.count >= 2 else {
      throw AsrEngineError(AsrError.corruptAudio, "WAV has no audio data")
    }

    return PcmAudio(samples: floats(data.subdata(in: range)), sampleRate: sampleRate)
  }

  /// Wraps little-endian 16-bit PCM handed straight over the method channel.
  static func fromPcm16(_ data: Data, sampleRate: Int) throws -> PcmAudio {
    guard data.count >= 2 else {
      throw AsrEngineError(AsrError.corruptAudio, "Empty PCM buffer")
    }
    return PcmAudio(samples: floats(data), sampleRate: sampleRate)
  }

  private static func floats(_ data: Data) -> [Float] {
    let count = min(data.count / 2, maxSamples)
    var samples = [Float](repeating: 0, count: count)
    data.withUnsafeBytes { raw in
      let base = raw.bindMemory(to: UInt8.self).baseAddress!
      for index in 0..<count {
        let low = UInt16(base[index * 2])
        let high = UInt16(base[index * 2 + 1])
        // NeMo trains on torchaudio's [-1, 1) convention: divide by 32768.
        samples[index] = Float(Int16(bitPattern: low | (high << 8))) / 32768.0
      }
    }
    return samples
  }

  private static func ascii(_ data: Data, _ offset: Int, _ length: Int) -> String {
    guard offset + length <= data.count else { return "" }
    return String(decoding: data[offset..<(offset + length)], as: UTF8.self)
  }

  private static func uint16(_ data: Data, _ offset: Int) -> UInt16 {
    guard offset + 2 <= data.count else { return 0 }
    return UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
  }

  private static func uint32(_ data: Data, _ offset: Int) -> UInt32 {
    guard offset + 4 <= data.count else { return 0 }
    return UInt32(data[offset]) | (UInt32(data[offset + 1]) << 8)
      | (UInt32(data[offset + 2]) << 16) | (UInt32(data[offset + 3]) << 24)
  }
}
