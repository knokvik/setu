# On-device ASR — status and decision required

## What was supplied

`indic_conformer_model/` — `ai4bharat/indic-conformer-600m-multilingual`,
dynamically quantised to int8.

| Property | Value |
|---|---|
| Licence | **MIT** — redistribution inside the APK is permitted, with attribution to AI4Bharat (§24.2 cleared) |
| Languages | 22 heads, including `hi` and `mr` |
| Encoder | `encoder.onnx`, **623 MB** int8 (from 2.4 GB fp32) |
| Decode paths | CTC greedy (`ctc_decoder.onnx`) and RNNT (`rnnt_decoder.onnx` + per-language joint heads) |
| Preprocessor | `preprocessor.ts` — **TorchScript, not ONNX** |
| Peak RAM | ~1.1 GB, per the model's own README |

## Why it cannot ship as-is

Measured against §19, on the reference device (₹8–10k, 3–4 GB RAM):

| Budget | Limit | This model |
|---|---|---|
| APK size incl. model | ≤ 180 MB · hard fail > 250 MB | 623 MB encoder alone |
| Peak RAM during ASR | ≤ 700 MB | ~1.1 GB |

The model's README states it was quantised to fit "next to an LLM on an **8 GB**
device". It is the right model family for a different class of hardware.

## §8.2 reduction ladder — three rungs already spent

1. ~~Quantise further~~ — already int8.
2. ~~Shrink beam width~~ — CTC greedy has no beam.
3. ~~Cap utterance length~~ — helps RAM during inference, not the 623 MB file.
4. **Smaller IndicASR variant** ← the remaining option.

## Decision required

**Option A (recommended).** Obtain a smaller, per-language IndicConformer
checkpoint for Hindi and Marathi. Keeps requirement D2 satisfied — still
AI4Bharat IndicASR — and fits the budgets.

**Option B.** Ship this checkpoint as a **download-on-first-use** model to
external storage rather than inside the APK, and gate the voice path behind a
RAM check. Breaks the §19 RAM budget on the reference device; §8.2 requires the
deviation to be documented here with the failing numbers, which is what this
file is.

## Work that is checkpoint-independent

None of this is wasted whichever option is taken:

- `IndicConformerAsrEngine` behind the existing `AsrEngine` interface
- Model loading with checksum verification (§4.4)
- **Log-mel feature extraction in Dart** — required because `preprocessor.ts` is
  TorchScript and ONNX Runtime cannot load it
- **Feature-extraction parity check** against the Python reference (§4.5). This
  is a MUST before trusting any transcript: a log-mel that is subtly wrong
  produces confident nonsense rather than an obvious failure.
- `docs/asr-benchmark.md` — on-disk size, peak RAM, 12 s latency, and WER over
  ≥ 30 recorded clinical phrases per language, measured on the reference device

## Audio capture

Not a blocker. The app already records **16 kHz mono WAV** via the `record`
package, which is the PCM16 the pipeline needs, and `record` also exposes a raw
`pcm16bits` stream. The Kotlin `AudioRecord` module in phases.md 4.2 and the
Pigeon bridge in 4.3 are therefore avoidable — the capture side can stay in
Dart.
