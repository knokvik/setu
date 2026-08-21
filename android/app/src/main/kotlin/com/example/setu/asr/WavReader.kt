package com.example.setu.asr

import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder

class AudioDecodeException(message: String) : Exception(message)

/** Decoded mono PCM, scaled to the [-1, 1) range the preprocessor expects. */
class PcmAudio(val samples: FloatArray, val sampleRate: Int) {
    val durationMs: Int
        get() = if (sampleRate <= 0) 0 else (samples.size * 1000L / sampleRate).toInt()
}

/**
 * Minimal RIFF/WAVE reader for the recorder contract: 16-bit PCM, mono.
 *
 * Deliberately not a general decoder. The recorder writes exactly one format,
 * and accepting more here would mean accepting formats the model was never
 * calibrated for — silently degraded transcripts are worse than a clean
 * `corrupt_audio` and a manual-entry prompt.
 */
object WavReader {

    private const val MAX_SAMPLES = 16000 * 120 // 2 minutes at 16 kHz

    fun read(path: String): PcmAudio {
        val file = File(path)
        if (!file.isFile || file.length() < 44) {
            throw AudioDecodeException("Not a readable WAV file: $path")
        }

        RandomAccessFile(file, "r").use { raf ->
            val header = ByteArray(12)
            raf.readFully(header)
            if (String(header, 0, 4, Charsets.US_ASCII) != "RIFF" ||
                String(header, 8, 4, Charsets.US_ASCII) != "WAVE"
            ) {
                throw AudioDecodeException("Missing RIFF/WAVE header")
            }

            var sampleRate = 0
            var channels = 0
            var bitsPerSample = 0
            var formatTag = 0
            var dataOffset = -1L
            var dataLength = 0L

            val chunkHeader = ByteArray(8)
            while (raf.filePointer + 8 <= raf.length()) {
                raf.readFully(chunkHeader)
                val id = String(chunkHeader, 0, 4, Charsets.US_ASCII)
                val size = ByteBuffer.wrap(chunkHeader, 4, 4)
                    .order(ByteOrder.LITTLE_ENDIAN).int.toLong() and 0xFFFFFFFFL
                val body = raf.filePointer

                when {
                    id == "fmt " && size >= 16 -> {
                        val fmt = ByteArray(16)
                        raf.readFully(fmt)
                        val buffer = ByteBuffer.wrap(fmt).order(ByteOrder.LITTLE_ENDIAN)
                        formatTag = buffer.short.toInt() and 0xFFFF
                        channels = buffer.short.toInt() and 0xFFFF
                        sampleRate = buffer.int
                        buffer.int // byte rate
                        buffer.short // block align
                        bitsPerSample = buffer.short.toInt() and 0xFFFF
                    }
                    id == "data" -> {
                        dataOffset = body
                        dataLength = minOf(size, raf.length() - body)
                    }
                }
                // Chunks are word-aligned.
                val next = body + size + (size and 1L)
                if (next <= body || next > raf.length()) break
                raf.seek(next)
            }

            if (formatTag != 1) throw AudioDecodeException("WAV is not uncompressed PCM")
            if (channels != 1) throw AudioDecodeException("Expected mono audio, got $channels channels")
            if (bitsPerSample != 16) throw AudioDecodeException("Expected 16-bit PCM, got $bitsPerSample")
            if (dataOffset < 0 || dataLength < 2) throw AudioDecodeException("WAV has no audio data")

            val count = (dataLength / 2).toInt().coerceAtMost(MAX_SAMPLES)
            val bytes = ByteArray(count * 2)
            raf.seek(dataOffset)
            raf.readFully(bytes)

            return PcmAudio(fromInt16(bytes, count), sampleRate)
        }
    }

    /** Wraps little-endian 16-bit PCM handed straight over the method channel. */
    fun fromPcm16(bytes: ByteArray, sampleRate: Int): PcmAudio {
        val count = (bytes.size / 2).coerceAtMost(MAX_SAMPLES)
        if (count == 0) throw AudioDecodeException("Empty PCM buffer")
        return PcmAudio(fromInt16(bytes, count), sampleRate)
    }

    private fun fromInt16(bytes: ByteArray, count: Int): FloatArray {
        val buffer = ByteBuffer.wrap(bytes, 0, count * 2).order(ByteOrder.LITTLE_ENDIAN)
        val samples = FloatArray(count)
        for (index in 0 until count) {
            // NeMo trains on torchaudio's [-1, 1) convention: divide by 32768.
            samples[index] = buffer.short / 32768.0f
        }
        return samples
    }
}
