import Accelerate
import Foundation

/// Native reimplementation of the NeMo `AudioToMelSpectrogramPreprocessor` that
/// upstream ships as TorchScript (`assets/preprocessor.ts`).
///
/// Mirrors `android/.../asr/LogMelPreprocessor.kt` exactly -- the two are
/// checked against the same reference (`tools/export_preprocessor.py` documents
/// the traced graph). The only deliberate difference is that the FFT and the
/// mel projection go through Accelerate here rather than a hand-rolled radix-2
/// transform.
///
/// The traced graph, in order:
///
///   lengths  = n / hop + 1
///   waveform = x - preemph * shift_right(x)     // zero-padded on the left
///   padded   = reflect_pad(waveform, n_fft / 2)
///   spec     = |stft(padded, n_fft, hop, win_length, window, center: false)|^2
///   mel      = spec @ filters                   // (T, n_freq) x (n_freq, n_mels)
///   feats    = ln(mel + log_zero_guard)
///   feats    = (feats - mean_t) / (std_t + std_eps)   // per mel bin, over time
final class LogMelPreprocessor {

  struct Features {
    /// `[n_mels * frames]`, mel-major -- the (1, n_mels, T) layout the encoder wants.
    let values: [Float]
    let nMels: Int
    let frames: Int
  }

  let sampleRate: Int
  let nMels: Int

  private let nFft: Int
  private let hopLength: Int
  private let winLength: Int
  private let nFreq: Int
  private let padLeft: Int
  private let preemph: Float
  private let logZeroGuard: Float
  private let stdEps: Float

  /// Already zero-padded to `nFft` and centred, as `torch.stft` does.
  private let paddedWindow: [Float]
  /// Row-major `[freq][mel]`.
  private let melFilters: [Float]

  private let fftSetup: FFTSetup
  private let log2n: vDSP_Length

  private static let magic = "SETUPREP"
  private static let headerBytes = 8 + 9 * 4 + 3 * 4

  /// Reads `assets/preprocessor.bin` from a verified pack.
  init(packPath: String) throws {
    let url = URL(fileURLWithPath: packPath)
      .appendingPathComponent("assets")
      .appendingPathComponent("preprocessor.bin")
    guard let data = try? Data(contentsOf: url) else {
      throw AsrEngineError(AsrError.modelNotReady, "preprocessor.bin is missing from the model pack")
    }
    guard data.count >= Self.headerBytes else {
      throw AsrEngineError(AsrError.modelNotReady, "preprocessor.bin is truncated")
    }
    guard String(decoding: data[0..<8], as: UTF8.self) == Self.magic else {
      throw AsrEngineError(AsrError.modelNotReady, "preprocessor.bin has an unexpected magic header")
    }

    func uint32(_ index: Int) -> UInt32 {
      let offset = 8 + index * 4
      return UInt32(data[offset]) | (UInt32(data[offset + 1]) << 8)
        | (UInt32(data[offset + 2]) << 16) | (UInt32(data[offset + 3]) << 24)
    }
    func float32(_ index: Int) -> Float {
      Float(bitPattern: uint32(index))
    }

    let version = Int(uint32(0))
    guard version == 1 else {
      throw AsrEngineError(AsrError.modelNotReady, "preprocessor.bin version \(version) is not supported")
    }
    sampleRate = Int(uint32(1))
    nFft = Int(uint32(2))
    hopLength = Int(uint32(3))
    winLength = Int(uint32(4))
    nMels = Int(uint32(5))
    nFreq = Int(uint32(6))
    padLeft = Int(uint32(7))
    // index 8 is reserved
    preemph = float32(9)
    logZeroGuard = float32(10)
    stdEps = float32(11)

    let expected = Self.headerBytes + (winLength + nFreq * nMels) * 4
    guard data.count >= expected else {
      throw AsrEngineError(AsrError.modelNotReady, "preprocessor.bin is shorter than its header declares")
    }

    var window = [Float](repeating: 0, count: winLength)
    var filters = [Float](repeating: 0, count: nFreq * nMels)
    data.withUnsafeBytes { raw in
      let base = raw.baseAddress!.advanced(by: Self.headerBytes)
      memcpy(&window, base, winLength * 4)
      memcpy(&filters, base.advanced(by: winLength * 4), nFreq * nMels * 4)
    }
    melFilters = filters

    // torch.stft pads a short window to n_fft by centring it. Doing that once,
    // here, keeps the per-frame loop a straight multiply.
    var padded = [Float](repeating: 0, count: nFft)
    let offset = (nFft - winLength) / 2
    for index in 0..<winLength { padded[offset + index] = window[index] }
    paddedWindow = padded

    log2n = vDSP_Length(round(log2(Double(nFft))))
    guard (1 << Int(log2n)) == nFft,
          let setup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))
    else {
      throw AsrEngineError(AsrError.inferenceFailed, "Could not create a \(nFft)-point FFT setup")
    }
    fftSetup = setup
  }

  deinit {
    vDSP_destroy_fftsetup(fftSetup)
  }

  func frameCount(sampleCount: Int) -> Int { sampleCount / hopLength + 1 }

  func process(_ samples: [Float]) throws -> Features {
    guard !samples.isEmpty else {
      throw AsrEngineError(AsrError.noSpeechDetected, "no audio samples")
    }

    let frames = frameCount(sampleCount: samples.count)

    // 1. Pre-emphasis. The traced graph zero-pads on the left, so the first
    //    sample passes through unfiltered.
    //    A plain loop rather than two vDSP passes: the vectorised form needs
    //    overlapping in-out access to the same array, which Swift's exclusivity
    //    checker traps on, and this is a rounding error next to the FFT.
    var emphasised = [Float](repeating: 0, count: samples.count)
    emphasised[0] = samples[0]
    for index in 1..<samples.count {
      emphasised[index] = samples[index] - preemph * samples[index - 1]
    }

    // 2. Reflect padding, so frame t is centred on sample t * hop.
    let padded = reflectPad(emphasised, pad: padLeft)

    let half = nFft / 2
    var realp = [Float](repeating: 0, count: half)
    var imagp = [Float](repeating: 0, count: half)
    var windowed = [Float](repeating: 0, count: nFft)
    // Spectrogram in (T, n_freq) row-major, so the mel projection is one GEMM.
    var spectrogram = [Float](repeating: 0, count: frames * nFreq)

    for t in 0..<frames {
      let start = t * hopLength
      for k in 0..<nFft {
        let index = start + k
        windowed[k] = index < padded.count ? padded[index] * paddedWindow[k] : 0
      }

      realp.withUnsafeMutableBufferPointer { realBuffer in
        imagp.withUnsafeMutableBufferPointer { imagBuffer in
          var split = DSPSplitComplex(realp: realBuffer.baseAddress!,
                                      imagp: imagBuffer.baseAddress!)
          windowed.withUnsafeBufferPointer { source in
            source.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: half) {
              vDSP_ctoz($0, 2, &split, 1, vDSP_Length(half))
            }
          }
          vDSP_fft_zrip(fftSetup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
        }
      }

      // vDSP_fft_zrip returns values scaled by 2, and packs DC in realp[0] and
      // Nyquist in imagp[0]. Undo both before squaring.
      let dc = realp[0] * 0.5
      let nyquist = imagp[0] * 0.5
      let row = t * nFreq
      spectrogram[row] = dc * dc
      spectrogram[row + half] = nyquist * nyquist
      for k in 1..<half {
        let re = realp[k] * 0.5
        let im = imagp[k] * 0.5
        spectrogram[row + k] = re * re + im * im
      }
    }

    // 3. Mel projection: (frames, n_freq) x (n_freq, n_mels) -> (frames, n_mels).
    var melTime = [Float](repeating: 0, count: frames * nMels)
    vDSP_mmul(spectrogram, 1, melFilters, 1, &melTime, 1,
              vDSP_Length(frames), vDSP_Length(nMels), vDSP_Length(nFreq))

    // 4. Transpose to mel-major and take the log. Each vDSP call writes to a
    //    fresh buffer; aliasing input and output would be an exclusivity trap.
    var transposed = [Float](repeating: 0, count: nMels * frames)
    vDSP_mtrans(melTime, 1, &transposed, 1, vDSP_Length(nMels), vDSP_Length(frames))

    var guardValue = logZeroGuard
    var shifted = [Float](repeating: 0, count: transposed.count)
    vDSP_vsadd(transposed, 1, &guardValue, &shifted, 1, vDSP_Length(transposed.count))

    var features = [Float](repeating: 0, count: shifted.count)
    var count = Int32(shifted.count)
    vvlogf(&features, shifted, &count)

    normalisePerFeature(&features, frames: frames)
    return Features(values: features, nMels: nMels, frames: frames)
  }

  /// NeMo's `per_feature` normalisation: zero mean, unit variance per mel bin
  /// across time. The (n - 1) divisor and the `+ stdEps` (rather than a clamped
  /// std) both matter -- they shift low-energy bins enough to change the decoded
  /// token on quiet recordings.
  private func normalisePerFeature(_ features: inout [Float], frames: Int) {
    guard frames >= 2 else { return }
    let varianceFloor: Float = 5.9604645e-8  // 2^-24, as in the traced clamp
    let mels = nMels
    let eps = stdEps
    features.withUnsafeMutableBufferPointer { buffer in
      for m in 0..<mels {
        let base = m * frames
        var sum: Double = 0
        for t in 0..<frames { sum += Double(buffer[base + t]) }
        let mean = Float(sum / Double(frames))

        var squares: Double = 0
        for t in 0..<frames {
          let delta = Double(buffer[base + t] - mean)
          squares += delta * delta
        }
        let variance = max(Float(squares / Double(frames - 1)), varianceFloor)
        let scale = 1.0 / (sqrt(variance) + eps)
        for t in 0..<frames {
          buffer[base + t] = (buffer[base + t] - mean) * scale
        }
      }
    }
  }

  private func reflectPad(_ input: [Float], pad: Int) -> [Float] {
    guard pad > 0 else { return input }
    var output = [Float](repeating: 0, count: input.count + 2 * pad)
    for index in 0..<input.count { output[pad + index] = input[index] }
    for index in 0..<pad {
      // Reflection excludes the edge sample itself, matching torch's "reflect"
      // mode. Short inputs clamp rather than wrap.
      output[pad - 1 - index] = input[min(index + 1, input.count - 1)]
      output[pad + input.count + index] = input[max(input.count - 2 - index, 0)]
    }
    return output
  }
}
