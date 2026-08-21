import Flutter
import Foundation
import UIKit

/// `setu/onnx_asr` -- the platform channel behind `OnnxSpeechToTextService`.
///
/// The iOS mirror of `android/.../asr/OnnxAsrPlugin.kt`; same method, same
/// argument names, same result keys.
///
/// Method `transcribe`:
///   in   pack_path    String   the verified pack directory owned by ModelRepository
///        audio_path   String?  a 16 kHz mono 16-bit WAV file, or
///        pcm_s16      FlutterStandardTypedData?  raw little-endian PCM
///        sample_rate  Int      defaults to 16000
///        language     String   primary subtag, e.g. "hi"
///   out  text          String
///        confidence    Double
///        language      String
///        error         String?  nil on success; see `AsrError`
///        duration_ms   Int
///        model_version String
///
/// **No error ever crosses this channel.** Every failure path -- missing pack,
/// unsupported language, corrupt audio, low memory, a throw from inside ONNX
/// Runtime -- comes back as an `error` string in an otherwise well-formed
/// result map. `FlutterError` is never returned, so the Dart side always
/// receives a value it can route to manual entry. Anything else would put ASR
/// on the critical path of a clinical assessment.
final class OnnxAsrPlugin: NSObject, FlutterPlugin {

  static let channelName = "setu/onnx_asr"
  private static let defaultSampleRate = 16000
  private static let modelVersion = "indicconformer-600m"

  /// One serial queue: inference is CPU-bound and already multi-threaded inside
  /// ORT, and serialising calls means a second tap cannot double the memory
  /// footprint of a session that is mid-run.
  private let queue = DispatchQueue(label: "setu.onnx.asr", qos: .userInitiated)

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName, binaryMessenger: registrar.messenger())
    let instance = OnnxAsrPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.addApplicationDelegate(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "transcribe":
      transcribe(call, result)
    case "release":
      queue.async { OnnxAsrEngine.release() }
      result(true)
    case "isAvailable":
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func transcribe(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    // Arguments are read on the platform thread so a malformed call fails fast,
    // then everything expensive moves to the serial queue.
    let arguments = call.arguments as? [String: Any] ?? [:]
    let packPath = arguments["pack_path"] as? String
    let audioPath = arguments["audio_path"] as? String
    let pcm = (arguments["pcm_s16"] as? FlutterStandardTypedData)?.data
    let sampleRate = arguments["sample_rate"] as? Int ?? Self.defaultSampleRate
    let language = (arguments["language"] as? String ?? "hi")
      .lowercased()
      .split(whereSeparator: { $0 == "-" || $0 == "_" })
      .first
      .map(String.init) ?? "hi"

    guard let packPath, !packPath.isEmpty else {
      result(Self.failure(AsrError.modelNotReady, language: language, durationMs: 0))
      return
    }
    guard (audioPath?.isEmpty == false) || pcm != nil else {
      result(Self.failure(AsrError.corruptAudio, language: language, durationMs: 0))
      return
    }

    queue.async {
      let started = DispatchTime.now().uptimeNanoseconds
      func elapsedMs() -> Int {
        Int((DispatchTime.now().uptimeNanoseconds &- started) / 1_000_000)
      }

      let payload: [String: Any?]
      do {
        let audio: PcmAudio
        if let pcm {
          audio = try WavReader.fromPcm16(pcm, sampleRate: sampleRate)
        } else {
          audio = try WavReader.read(path: audioPath!)
        }
        let engine = try OnnxAsrEngine.acquire(packPath: packPath)
        let transcript = try engine.transcribe(audio: audio, language: language)
        payload = [
          "text": transcript.text,
          "confidence": transcript.confidence,
          "language": language,
          "error": nil,
          "duration_ms": elapsedMs(),
          "model_version": engine.modelVersion,
        ]
      } catch let error as AsrEngineError {
        payload = Self.failure(error.code, language: language, durationMs: elapsedMs())
      } catch {
        // Anything else at all -- including a throw from deep inside ORT --
        // still has to come back as a routable result rather than a crash.
        payload = Self.failure(
          AsrError.inferenceFailed, language: language, durationMs: elapsedMs())
      }

      DispatchQueue.main.async { result(payload) }
    }
  }

  private static func failure(_ code: String, language: String, durationMs: Int) -> [String: Any?] {
    [
      "text": "",
      "confidence": 0.0,
      "language": language,
      "error": code,
      "duration_ms": durationMs,
      "model_version": modelVersion,
    ]
  }

  // A cached session pins hundreds of megabytes. Handing it back the moment the
  // system asks is what keeps the app off the jetsam list while an assessment is
  // still open; the next transcription simply pays the load cost again.
  func applicationDidReceiveMemoryWarning(_ application: UIApplication) {
    queue.async { OnnxAsrEngine.release() }
  }

  func applicationDidEnterBackground(_ application: UIApplication) {
    queue.async { OnnxAsrEngine.release() }
  }
}
