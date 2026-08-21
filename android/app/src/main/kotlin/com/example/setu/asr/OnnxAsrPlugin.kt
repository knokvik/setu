package com.example.setu.asr

import android.content.ComponentCallbacks2
import android.content.Context
import android.content.res.Configuration
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * `setu/onnx_asr` -- the platform channel behind `OnnxSpeechToTextService`.
 *
 * Method `transcribe`:
 *   in   pack_path    String  the verified pack directory owned by ModelRepository
 *        audio_path   String? a 16 kHz mono 16-bit WAV file, or
 *        pcm_s16      ByteArray? raw little-endian PCM (one of the two required)
 *        sample_rate  Int     defaults to 16000
 *        language     String  primary subtag, e.g. "hi"
 *   out  text          String
 *        confidence    Double
 *        language      String
 *        error         String?  null on success; see [AsrError]
 *        duration_ms   Int
 *        model_version String
 *
 * **No exception ever crosses this channel.** Every failure path -- missing
 * pack, unsupported language, corrupt audio, low memory, OOM, a native crash
 * inside ONNX Runtime -- is caught and returned as an `error` string with an
 * otherwise well-formed result map. `result.error(...)` is never called, so the
 * Dart side always receives a value it can route to manual entry. Anything else
 * would put ASR on the critical path of a clinical assessment.
 */
class OnnxAsrPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, ComponentCallbacks2 {

    companion object {
        const val CHANNEL = "setu/onnx_asr"
        private const val DEFAULT_SAMPLE_RATE = 16000
    }

    private var channel: MethodChannel? = null
    private var context: Context? = null

    // One worker: inference is CPU-bound and already multi-threaded inside ORT,
    // and serialising calls means a second tap cannot double the memory
    // footprint of a session that is mid-run.
    private val worker = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "setu-onnx-asr").apply { isDaemon = true }
    }
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
        binding.applicationContext.registerComponentCallbacks(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        binding.applicationContext.unregisterComponentCallbacks(this)
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
        OnnxAsrEngine.release()
        worker.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "transcribe" -> transcribe(call, result)
            "release" -> {
                worker.execute { OnnxAsrEngine.release() }
                result.success(true)
            }
            "isAvailable" -> result.success(true)
            else -> result.notImplemented()
        }
    }

    private fun transcribe(call: MethodCall, result: MethodChannel.Result) {
        // Arguments are read on the platform thread so a malformed call fails
        // fast, then everything expensive moves to the worker.
        val packPath = call.argument<String>("pack_path")
        val audioPath = call.argument<String>("audio_path")
        val pcm = call.argument<ByteArray>("pcm_s16")
        val sampleRate = call.argument<Int>("sample_rate") ?: DEFAULT_SAMPLE_RATE
        val language = (call.argument<String>("language") ?: "hi")
            .lowercase()
            .substringBefore('-')
            .substringBefore('_')

        val appContext = context
        if (appContext == null) {
            result.success(failure(AsrError.UNAVAILABLE, language, 0))
            return
        }
        if (packPath.isNullOrBlank()) {
            result.success(failure(AsrError.MODEL_NOT_READY, language, 0))
            return
        }
        if (audioPath.isNullOrBlank() && pcm == null) {
            result.success(failure(AsrError.CORRUPT_AUDIO, language, 0))
            return
        }

        worker.execute {
            val started = System.nanoTime()
            val payload = runCatching {
                val audio = if (pcm != null) {
                    WavReader.fromPcm16(pcm, sampleRate)
                } else {
                    WavReader.read(audioPath!!)
                }
                val engine = OnnxAsrEngine.acquire(appContext, packPath)
                val transcript = engine.transcribe(audio, language)
                mapOf(
                    "text" to transcript.text,
                    "confidence" to transcript.confidence,
                    "language" to language,
                    "error" to null,
                    "duration_ms" to elapsedMs(started),
                    "model_version" to engine.modelVersion,
                )
            }.getOrElse { throwable ->
                // Anything at all. A Throwable rather than an Exception,
                // because OutOfMemoryError and UnsatisfiedLinkError are exactly
                // the failures a 650 MB graph on a budget phone produces, and
                // both must still come back as a routable result.
                val code = when (throwable) {
                    is AsrEngineException -> throwable.code
                    is AudioDecodeException -> AsrError.CORRUPT_AUDIO
                    is OutOfMemoryError -> {
                        OnnxAsrEngine.release()
                        AsrError.LOW_MEMORY
                    }
                    is UnsatisfiedLinkError -> AsrError.UNAVAILABLE
                    else -> AsrError.INFERENCE_FAILED
                }
                failure(code, language, elapsedMs(started))
            }
            main.post { result.success(payload) }
        }
    }

    private fun elapsedMs(startedNanos: Long): Int =
        ((System.nanoTime() - startedNanos) / 1_000_000L).toInt()

    private fun failure(code: String, language: String, durationMs: Int): Map<String, Any?> =
        mapOf(
            "text" to "",
            "confidence" to 0.0,
            "language" to language,
            "error" to code,
            "duration_ms" to durationMs,
            "model_version" to "indicconformer-600m",
        )

    // --- ComponentCallbacks2 -------------------------------------------------
    //
    // A cached session pins hundreds of megabytes. Handing it back the moment
    // the system asks is what keeps the app off the low-memory killer's list
    // while an assessment is still open; the next transcription simply pays the
    // load cost again.

    override fun onTrimMemory(level: Int) {
        if (level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW) {
            worker.execute { OnnxAsrEngine.release() }
        }
    }

    override fun onLowMemory() {
        worker.execute { OnnxAsrEngine.release() }
    }

    override fun onConfigurationChanged(configuration: Configuration) = Unit
}
