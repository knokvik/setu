package com.example.setu.asr

import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.ln
import kotlin.math.sqrt

/**
 * Native reimplementation of the NeMo `AudioToMelSpectrogramPreprocessor` that
 * upstream ships as TorchScript (`assets/preprocessor.ts`).
 *
 * Running TorchScript on device would mean bundling PyTorch Mobile alongside
 * ONNX Runtime for one spectrogram, so instead `tools/export_preprocessor.py`
 * lifts the two data tables out of the archive — the analysis window and the
 * mel filterbank — into `assets/preprocessor.bin`, and the arithmetic is
 * reproduced here. The traced graph it mirrors, in order:
 *
 *   lengths  = n // hop + 1
 *   waveform = x - preemph * shift_right(x)      // x[-1] repeated as x[0]
 *   padded   = reflect_pad(waveform, n_fft / 2)
 *   spec     = |stft(padded, n_fft, hop, win_length, window, center=false)|^2
 *   mel      = spec @ filters                    // (T, n_freq) x (n_freq, n_mels)
 *   feats    = ln(mel + log_zero_guard)
 *   feats    = (feats - mean_t) / (std_t + std_eps)   // per mel bin, over time
 *
 * Two details are easy to get wrong and are called out where they happen: the
 * window is zero-padded to `n_fft` *centred*, matching `torch.stft`, and the
 * variance uses the unbiased (n - 1) divisor, matching NeMo's `per_feature`
 * normalisation.
 */
class LogMelPreprocessor private constructor(
    val sampleRate: Int,
    private val nFft: Int,
    private val hopLength: Int,
    private val winLength: Int,
    val nMels: Int,
    private val nFreq: Int,
    private val padLeft: Int,
    private val preemph: Float,
    private val logZeroGuard: Float,
    private val stdEps: Float,
    /** Already zero-padded to [nFft] and centred, as `torch.stft` does. */
    private val paddedWindow: FloatArray,
    /** Row-major `[freq][mel]`. */
    private val melFilters: FloatArray,
) {

    companion object {
        private const val MAGIC = "SETUPREP"
        private const val HEADER_BYTES = 8 + 9 * 4 + 3 * 4

        /** Reads `assets/preprocessor.bin` from a verified pack. */
        fun load(packPath: String): LogMelPreprocessor {
            val file = File(packPath, "assets/preprocessor.bin")
            if (!file.isFile) {
                throw IllegalStateException("preprocessor.bin is missing from the model pack")
            }
            val bytes = file.readBytes()
            if (bytes.size < HEADER_BYTES) {
                throw IllegalStateException("preprocessor.bin is truncated")
            }
            if (String(bytes, 0, 8, Charsets.US_ASCII) != MAGIC) {
                throw IllegalStateException("preprocessor.bin has an unexpected magic header")
            }

            val header = ByteBuffer.wrap(bytes, 8, HEADER_BYTES - 8).order(ByteOrder.LITTLE_ENDIAN)
            val version = header.int
            if (version != 1) {
                throw IllegalStateException("preprocessor.bin version $version is not supported")
            }
            val sampleRate = header.int
            val nFft = header.int
            val hopLength = header.int
            val winLength = header.int
            val nMels = header.int
            val nFreq = header.int
            val padLeft = header.int
            header.int // reserved
            val preemph = header.float
            val logZeroGuard = header.float
            val stdEps = header.float

            val expected = HEADER_BYTES + (winLength + nFreq * nMels) * 4
            if (bytes.size < expected) {
                throw IllegalStateException("preprocessor.bin is shorter than its header declares")
            }

            val body = ByteBuffer.wrap(bytes, HEADER_BYTES, expected - HEADER_BYTES)
                .order(ByteOrder.LITTLE_ENDIAN)
            val window = FloatArray(winLength) { body.float }
            val filters = FloatArray(nFreq * nMels) { body.float }

            // torch.stft pads a short window to n_fft by centring it. Doing the
            // padding once, here, keeps the per-frame loop a straight multiply.
            val padded = FloatArray(nFft)
            val offset = (nFft - winLength) / 2
            System.arraycopy(window, 0, padded, offset, winLength)

            return LogMelPreprocessor(
                sampleRate = sampleRate,
                nFft = nFft,
                hopLength = hopLength,
                winLength = winLength,
                nMels = nMels,
                nFreq = nFreq,
                padLeft = padLeft,
                preemph = preemph,
                logZeroGuard = logZeroGuard,
                stdEps = stdEps,
                paddedWindow = padded,
                melFilters = filters,
            )
        }
    }

    /** Features laid out as the encoder wants them: `[n_mels * frames]`, mel-major. */
    class Features(val values: FloatArray, val nMels: Int, val frames: Int)

    fun frameCount(sampleCount: Int): Int = sampleCount / hopLength + 1

    fun process(samples: FloatArray): Features {
        if (samples.isEmpty()) throw IllegalArgumentException("no audio samples")

        val frames = frameCount(samples.size)

        // 1. Pre-emphasis. The traced graph zero-pads on the left, so the
        //    first sample passes through unfiltered.
        val emphasised = FloatArray(samples.size)
        emphasised[0] = samples[0]
        for (index in 1 until samples.size) {
            emphasised[index] = samples[index] - preemph * samples[index - 1]
        }

        // 2. Reflect padding, so frame t is centred on sample t * hop.
        val padded = reflectPad(emphasised, padLeft)

        val fft = RealFft(nFft)
        val frame = FloatArray(nFft)
        val power = FloatArray(nFreq)
        // Mel-major output: features[m * frames + t], which is exactly the
        // (1, n_mels, T) layout the encoder input expects.
        val features = FloatArray(nMels * frames)

        for (t in 0 until frames) {
            val start = t * hopLength
            for (k in 0 until nFft) {
                val index = start + k
                frame[k] = if (index < padded.size) padded[index] * paddedWindow[k] else 0.0f
            }
            fft.powerSpectrum(frame, power)

            // 3. Mel projection. The filterbank is sparse (each mel bin touches
            //    a handful of frequency bins), but at 80 x 257 a dense pass is
            //    a few hundred microseconds per frame — not worth a CSR layout.
            for (m in 0 until nMels) {
                var sum = 0.0f
                var offset = m
                for (f in 0 until nFreq) {
                    sum += power[f] * melFilters[offset]
                    offset += nMels
                }
                features[m * frames + t] = ln(sum + logZeroGuard)
            }
        }

        normalisePerFeature(features, frames)
        return Features(features, nMels, frames)
    }

    /**
     * NeMo's `per_feature` normalisation: zero mean, unit variance per mel bin
     * across time. The (n - 1) divisor and the `+ stdEps` (rather than a
     * clamped std) both matter — they shift low-energy bins enough to change
     * the decoded token on quiet recordings.
     */
    private fun normalisePerFeature(features: FloatArray, frames: Int) {
        if (frames < 2) return
        val varianceFloor = 5.9604645e-8f // 2^-24, as in the traced clamp
        for (m in 0 until nMels) {
            val base = m * frames
            var sum = 0.0
            for (t in 0 until frames) sum += features[base + t]
            val mean = (sum / frames).toFloat()

            var squares = 0.0
            for (t in 0 until frames) {
                val delta = (features[base + t] - mean).toDouble()
                squares += delta * delta
            }
            val variance = (squares / (frames - 1)).toFloat().coerceAtLeast(varianceFloor)
            val scale = 1.0f / (sqrt(variance) + stdEps)
            for (t in 0 until frames) {
                features[base + t] = (features[base + t] - mean) * scale
            }
        }
    }

    private fun reflectPad(input: FloatArray, pad: Int): FloatArray {
        if (pad <= 0) return input
        val output = FloatArray(input.size + 2 * pad)
        System.arraycopy(input, 0, output, pad, input.size)
        for (index in 0 until pad) {
            // Reflection excludes the edge sample itself, matching torch's
            // "reflect" mode. Short inputs are clamped rather than wrapping.
            output[pad - 1 - index] = input[(index + 1).coerceAtMost(input.size - 1)]
            output[pad + input.size + index] =
                input[(input.size - 2 - index).coerceAtLeast(0)]
        }
        return output
    }
}

/**
 * Radix-2 FFT specialised for a real input, used only to get `|X(f)|^2`.
 *
 * The real signal is packed into an n/2-point complex transform and unpacked
 * afterwards, which halves the work versus zero-filling an imaginary part.
 */
internal class RealFft(private val n: Int) {

    init {
        require(n > 0 && (n and (n - 1)) == 0) { "FFT size must be a power of two" }
    }

    private val half = n / 2
    private val re = FloatArray(half)
    private val im = FloatArray(half)
    private val cos = FloatArray(half / 2)
    private val sin = FloatArray(half / 2)
    private val unpackCos = FloatArray(half)
    private val unpackSin = FloatArray(half)
    private val reversed = IntArray(half)

    init {
        for (index in 0 until half / 2) {
            val angle = -2.0 * Math.PI * index / half
            cos[index] = kotlin.math.cos(angle).toFloat()
            sin[index] = kotlin.math.sin(angle).toFloat()
        }
        for (index in 0 until half) {
            val angle = -Math.PI * index / half
            unpackCos[index] = kotlin.math.cos(angle).toFloat()
            unpackSin[index] = kotlin.math.sin(angle).toFloat()
        }
        var bits = 0
        while ((1 shl bits) < half) bits++
        for (index in 0 until half) {
            var value = index
            var rev = 0
            for (bit in 0 until bits) {
                rev = (rev shl 1) or (value and 1)
                value = value shr 1
            }
            reversed[index] = rev
        }
    }

    /** Writes `n / 2 + 1` power values for the real signal in [input]. */
    fun powerSpectrum(input: FloatArray, output: FloatArray) {
        // Pack even samples as the real part, odd samples as the imaginary part.
        for (index in 0 until half) {
            val target = reversed[index]
            re[target] = input[2 * index]
            im[target] = input[2 * index + 1]
        }

        var size = 2
        while (size <= half) {
            val stepping = half / size
            val halfSize = size / 2
            var start = 0
            while (start < half) {
                var twiddle = 0
                for (offset in 0 until halfSize) {
                    val a = start + offset
                    val b = a + halfSize
                    val wr = cos[twiddle]
                    val wi = sin[twiddle]
                    val tr = re[b] * wr - im[b] * wi
                    val ti = re[b] * wi + im[b] * wr
                    re[b] = re[a] - tr
                    im[b] = im[a] - ti
                    re[a] += tr
                    im[a] += ti
                    twiddle += stepping
                }
                start += size
            }
            size = size shl 1
        }

        // Unpack the n/2-point complex spectrum into the real spectrum.
        // Bin 0 and bin n/2 are purely real and fall out of the packing
        // directly; the rest come from the even/odd symmetry split.
        val zeroReal = re[0] + im[0]
        val nyquist = re[0] - im[0]
        output[0] = zeroReal * zeroReal
        output[half] = nyquist * nyquist

        for (k in 1 until half) {
            val mirror = half - k
            val evenR = 0.5f * (re[k] + re[mirror])
            val evenI = 0.5f * (im[k] - im[mirror])
            val oddR = 0.5f * (im[k] + im[mirror])
            val oddI = -0.5f * (re[k] - re[mirror])
            val wr = unpackCos[k]
            val wi = unpackSin[k]
            val realPart = evenR + (oddR * wr - oddI * wi)
            val imagPart = evenI + (oddR * wi + oddI * wr)
            output[k] = realPart * realPart + imagPart * imagPart
        }
    }
}
