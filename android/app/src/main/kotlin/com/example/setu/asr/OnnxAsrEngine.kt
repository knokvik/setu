package com.example.setu.asr

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.app.ActivityManager
import android.content.Context
import org.json.JSONObject
import java.io.File
import java.nio.FloatBuffer
import java.nio.LongBuffer
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.max

/** Raised for a condition the caller should surface as a typed `error`, not a crash. */
class AsrEngineException(val code: String, message: String) : Exception(message)

/**
 * On-device IndicConformer inference: log-mel -> Conformer encoder -> greedy CTC.
 *
 * Sessions are expensive (the encoder graph is several hundred MB) so they are
 * built once per pack path and reused. [release] drops them; the plugin also
 * drops them when Android signals memory pressure.
 *
 * RNN-T decoding is deliberately not implemented. The pack ships joint networks
 * for it, but greedy CTC is one extra matmul and a single pass over the frames,
 * whereas RNN-T is an autoregressive loop with a 640-wide LSTM per emitted
 * symbol -- several times the latency on a low-end phone, for an accuracy gain
 * the human gate already exists to absorb.
 */
class OnnxAsrEngine private constructor(
    private val packPath: String,
    private val environment: OrtEnvironment,
    private val encoder: OrtSession,
    private val ctcDecoder: OrtSession,
    private val preprocessor: LogMelPreprocessor,
    private val vocabulary: JSONObject,
    private val languageMasks: JSONObject,
    private val blankId: Int,
    val modelVersion: String,
) : AutoCloseable {

    companion object {
        /**
         * Free RAM the engine insists on before it will build a session.
         *
         * ONNX Runtime maps the weights and then allocates activations
         * natively, so the Java heap limit says nothing useful here --
         * available system memory does. The multiplier covers arena growth
         * during the first run; the headroom keeps the foreground UI and the
         * recorder alive, so one transcription attempt cannot take the whole
         * assessment down with it.
         *
         * Below this the engine refuses to load and reports `low_memory`, which
         * routes the worker to manual entry. That is a much better outcome than
         * the kernel killing the process mid-assessment.
         */
        private const val WEIGHT_MEMORY_MULTIPLIER = 1.15
        private const val MEMORY_HEADROOM_BYTES = 160L * 1024 * 1024
        private const val ABSOLUTE_MINIMUM_FREE_BYTES = 320L * 1024 * 1024

        private const val MAX_AUDIO_SECONDS = 45
        private const val MIN_AUDIO_SAMPLES = 1600 // 100 ms at 16 kHz

        private val lock = Any()
        private var cached: OnnxAsrEngine? = null

        /** Returns the cached engine for [packPath], building it on first use. */
        fun acquire(context: Context, packPath: String): OnnxAsrEngine = synchronized(lock) {
            val existing = cached
            if (existing != null) {
                if (existing.packPath == packPath) return existing
                releaseLocked()
            }
            val engine = build(context, packPath)
            cached = engine
            return engine
        }

        fun release() = synchronized(lock) { releaseLocked() }

        private fun releaseLocked() {
            try {
                cached?.close()
            } catch (_: Throwable) {
                // Releasing must never propagate: the process reclaims this
                // memory regardless, and there is no caller to inform.
            }
            cached = null
        }

        private fun build(context: Context, packPath: String): OnnxAsrEngine {
            val root = File(packPath)
            if (!root.isDirectory) {
                throw AsrEngineException(
                    AsrError.MODEL_NOT_READY,
                    "Model pack not found at $packPath",
                )
            }
            val encoderFile = File(root, "assets/encoder.onnx")
            val ctcFile = File(root, "assets/ctc_decoder.onnx")
            val vocabFile = File(root, "assets/vocab.json")
            val masksFile = File(root, "assets/language_masks.json")
            val configFile = File(root, "config.json")
            for (file in listOf(encoderFile, ctcFile, vocabFile, masksFile, configFile)) {
                if (!file.isFile) {
                    throw AsrEngineException(
                        AsrError.MODEL_NOT_READY,
                        "Model pack is incomplete: ${file.name} is missing",
                    )
                }
            }

            requireMemoryFor(context, encoderFile.length() + ctcFile.length())

            val config = JSONObject(configFile.readText())
            val preprocessor = LogMelPreprocessor.load(packPath)
            val vocabulary = JSONObject(vocabFile.readText())
            val masks = JSONObject(masksFile.readText())

            val environment = OrtEnvironment.getEnvironment()
            var encoderSession: OrtSession? = null
            try {
                encoderSession = environment.createSession(encoderFile.absolutePath, sessionOptions())
                val ctcSession = environment.createSession(ctcFile.absolutePath, sessionOptions())
                return OnnxAsrEngine(
                    packPath = packPath,
                    environment = environment,
                    encoder = encoderSession,
                    ctcDecoder = ctcSession,
                    preprocessor = preprocessor,
                    vocabulary = vocabulary,
                    languageMasks = masks,
                    blankId = config.optInt("BLANK_ID", 256),
                    modelVersion = "indicconformer-600m",
                )
            } catch (error: OutOfMemoryError) {
                encoderSession?.close()
                throw AsrEngineException(AsrError.LOW_MEMORY, "Out of memory loading the encoder")
            } catch (error: Throwable) {
                encoderSession?.close()
                throw AsrEngineException(
                    AsrError.INFERENCE_FAILED,
                    "Could not create an inference session: ${error.message}",
                )
            }
        }

        private fun sessionOptions(): OrtSession.SessionOptions {
            val options = OrtSession.SessionOptions()
            options.setOptimizationLevel(OrtSession.SessionOptions.OptLevel.ALL_OPT)
            // Leave a core for the UI and the recorder. Oversubscribing a
            // little-core phone makes latency worse, not better.
            val threads = max(1, Runtime.getRuntime().availableProcessors() - 1).coerceAtMost(4)
            options.setIntraOpNumThreads(threads)
            options.setInterOpNumThreads(1)
            options.setMemoryPatternOptimization(true)
            return options
        }

        private fun requireMemoryFor(context: Context, weightBytes: Long) {
            val manager = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
                ?: return
            val info = ActivityManager.MemoryInfo()
            manager.getMemoryInfo(info)

            val needed = max(
                (weightBytes * WEIGHT_MEMORY_MULTIPLIER).toLong() + MEMORY_HEADROOM_BYTES,
                ABSOLUTE_MINIMUM_FREE_BYTES,
            )
            if (info.lowMemory || info.availMem < needed) {
                throw AsrEngineException(
                    AsrError.LOW_MEMORY,
                    "Need ${needed / (1024 * 1024)} MB free, have ${info.availMem / (1024 * 1024)} MB",
                )
            }
        }
    }

    private val maskCache = HashMap<String, IntArray>()
    private val vocabCache = HashMap<String, Array<String>>()

    fun supportsLanguage(language: String): Boolean =
        vocabulary.has(language) && languageMasks.has(language)

    class Transcript(val text: String, val confidence: Double)

    /** Runs the full pipeline. Throws only [AsrEngineException]. */
    fun transcribe(audio: PcmAudio, language: String): Transcript {
        if (!supportsLanguage(language)) {
            throw AsrEngineException(
                AsrError.UNSUPPORTED_LANGUAGE,
                "The pack has no vocabulary for '$language'",
            )
        }
        if (audio.sampleRate != preprocessor.sampleRate) {
            throw AsrEngineException(
                AsrError.CORRUPT_AUDIO,
                "Expected ${preprocessor.sampleRate} Hz audio, got ${audio.sampleRate} Hz",
            )
        }
        if (audio.samples.size < MIN_AUDIO_SAMPLES) {
            throw AsrEngineException(AsrError.NO_SPEECH_DETECTED, "Recording is too short")
        }
        if (audio.samples.size > MAX_AUDIO_SECONDS * preprocessor.sampleRate) {
            throw AsrEngineException(AsrError.TOO_LONG, "Recording exceeds ${MAX_AUDIO_SECONDS}s")
        }

        val features = try {
            preprocessor.process(audio.samples)
        } catch (error: OutOfMemoryError) {
            throw AsrEngineException(AsrError.LOW_MEMORY, "Out of memory computing features")
        } catch (error: Throwable) {
            throw AsrEngineException(
                AsrError.CORRUPT_AUDIO,
                "Could not compute features: ${error.message}",
            )
        }

        val maskIndices = maskIndicesFor(language)
        val tokens = vocabularyFor(language)

        try {
            OnnxTensor.createTensor(
                environment,
                FloatBuffer.wrap(features.values),
                longArrayOf(1, features.nMels.toLong(), features.frames.toLong()),
            ).use { audioSignal ->
                OnnxTensor.createTensor(
                    environment,
                    LongBuffer.wrap(longArrayOf(features.frames.toLong())),
                    longArrayOf(1),
                ).use { lengths ->
                    val encoderInputs = encoder.inputNames.toList()
                    encoder.run(
                        mapOf(
                            encoderInputs[0] to audioSignal,
                            encoderInputs[1] to lengths,
                        )
                    ).use { encoded ->
                        // The encoder output is handed straight to the decoder
                        // as an OnnxValue. Materialising a (1, 1024, T) tensor
                        // into a Java array first would double peak memory for
                        // no benefit.
                        val encoderOutput = encoded.get(0)
                        val ctcInput = ctcDecoder.inputNames.first()
                        ctcDecoder.run(mapOf(ctcInput to encoderOutput)).use { decoded ->
                            val logits = decoded.get(0) as OnnxTensor
                            return greedyCtcDecode(logits, maskIndices, tokens)
                        }
                    }
                }
            }
        } catch (error: AsrEngineException) {
            throw error
        } catch (error: OutOfMemoryError) {
            throw AsrEngineException(AsrError.LOW_MEMORY, "Out of memory during inference")
        } catch (error: Throwable) {
            throw AsrEngineException(AsrError.INFERENCE_FAILED, "Inference failed: ${error.message}")
        }
    }

    /**
     * Greedy CTC over the language-masked vocabulary.
     *
     * The decoder emits scores over the union vocabulary of all 22 languages;
     * `language_masks.json` selects the 257 columns belonging to one script.
     * Renormalising over just those columns is what makes the confidence
     * meaningful -- against the full union it would be uniformly low and the
     * confidence bands that gate the draft would never fire.
     */
    private fun greedyCtcDecode(
        logits: OnnxTensor,
        maskIndices: IntArray,
        tokens: Array<String>,
    ): Transcript {
        val shape = logits.info.shape
        if (shape.size != 3) {
            throw AsrEngineException(
                AsrError.INFERENCE_FAILED,
                "Unexpected logits rank ${shape.size}",
            )
        }
        val frames = shape[1].toInt()
        val vocabSize = shape[2].toInt()
        val buffer = logits.floatBuffer

        val builder = StringBuilder()
        var probabilitySum = 0.0
        var emitted = 0
        var previous = -1
        val masked = FloatArray(maskIndices.size)

        for (t in 0 until frames) {
            val base = t * vocabSize
            var best = 0
            var bestValue = Float.NEGATIVE_INFINITY
            for (index in maskIndices.indices) {
                val value = buffer.get(base + maskIndices[index])
                masked[index] = value
                if (value > bestValue) {
                    bestValue = value
                    best = index
                }
            }

            // Standard CTC collapse: emit on a change of symbol, skip blanks.
            if (best != previous && best != blankId) {
                builder.append(tokens.getOrElse(best) { "" })
                probabilitySum += softmaxPeak(masked, bestValue)
                emitted++
            }
            previous = best
        }

        if (emitted == 0) {
            throw AsrEngineException(AsrError.NO_SPEECH_DETECTED, "No tokens were emitted")
        }

        // SentencePiece marks word starts with U+2581 LOWER ONE EIGHTH BLOCK.
        val text = builder.toString().replace('▁', ' ').trim()
        if (text.isEmpty()) {
            throw AsrEngineException(AsrError.NO_SPEECH_DETECTED, "Decoded to an empty string")
        }
        return Transcript(text, (probabilitySum / emitted).coerceIn(0.0, 1.0))
    }

    /** `softmax(values)[argmax]`, evaluated in the log domain for stability. */
    private fun softmaxPeak(values: FloatArray, peak: Float): Double {
        var sum = 0.0
        for (value in values) sum += exp((value - peak).toDouble())
        return exp(-ln(sum))
    }

    private fun maskIndicesFor(language: String): IntArray = synchronized(maskCache) {
        maskCache.getOrPut(language) {
            val mask = languageMasks.getJSONArray(language)
            val indices = ArrayList<Int>(257)
            for (index in 0 until mask.length()) {
                if (mask.getBoolean(index)) indices.add(index)
            }
            indices.toIntArray()
        }
    }

    private fun vocabularyFor(language: String): Array<String> = synchronized(vocabCache) {
        vocabCache.getOrPut(language) {
            val tokens = vocabulary.getJSONArray(language)
            Array(tokens.length()) { tokens.getString(it) }
        }
    }

    override fun close() {
        try {
            encoder.close()
        } finally {
            ctcDecoder.close()
        }
    }
}
