# Voice and the offline IndicConformer pack

## Boundaries

```text
AudioRecorderService (16 kHz mono 16-bit WAV)
              |
          MicRouter
        /           \
   FormVoice      LiveTalk
   Controller     Controller
        |             |
      SpeechToTextService  (AsrSpeechToTextService)
        |
      AsrService           <- chosen once by AsrServiceFactory
        |
   +----+--------------------+-------------------------+
   |                         |                         |
 Mock…Service        Http…Service (dev)        Onnx…Service
                     FastAPI /transcribe       MethodChannel
                                               'setu/onnx_asr'
                                                     |
                                          ModelRepository.getModelPath()
```

`core_triage` remains the only source of Red/Yellow/Green. ASR output is never
sent to the engine. Form extraction produces `EXTRACTED_UNCONFIRMED` values and
the Human Gate is still required before any deterministic decision.

## Who owns the model path

`lib/services/model_repository.dart` is the **only** file that knows where the
pack lives. It installs to a fixed internal location:

```text
<getApplicationDocumentsDirectory()>/models/indic_conformer/
```

* `isModelReady()` — synchronous; answers from the last `refresh()`.
* `refresh()` — re-verifies every manifest file's SHA-256 and the stored
  manifest digest.
* `downloadModel(baseUrl, onProgress:)` — streams each file into a staging
  directory *outside* the final path, SHA-256s it as it lands, and only renames
  staging into place once every file verifies. A half-written pack is never
  observable as ready.
* `getModelPath()` — the fixed path, or throws `ModelNotReadyException`.

No other file joins a path against the models directory, and only
`OnnxSpeechToTextService` calls `getModelPath()`. Verify with:

```bash
grep -rn "getModelPath\|models/indic_conformer" lib/ --include="*.dart"
```

## Choosing an engine

`AsrServiceFactory.create()` picks the implementation:

| Build | Backend |
| --- | --- |
| release | `OnnxSpeechToTextService`, always |
| debug/profile, no flag | `MockSpeechToTextService` |
| `--dart-define=SETU_ASR_BACKEND=http` | `HttpSpeechToTextService` |
| `--dart-define=SETU_ASR_BACKEND=onnx` | `OnnxSpeechToTextService` |

The release rule is not a default a flag can beat: `kReleaseMode` short-circuits
the switch, so a shipped build cannot be one `--dart-define` away from posting
patient audio to a developer's laptop. Because `kReleaseMode` is a compile-time
constant, the tree shaker also drops the mock and HTTP engines from the release
binary.

There is no cloud ASR fallback, by design.

## The debug-only folder picker

The 700 MB pack is usually already on a developer's machine. `Voice pack ->
DEBUG · load pack from a folder` copies it in instead of re-downloading.

It is unreachable in a release build: `DebugModelPicker.isAvailable` is
`kDebugMode`, every entry point re-checks `kDebugMode`, and the chosen path is
consumed exactly once by `ModelRepository.installFromDirectory`, which copies
and checksum-verifies into the fixed path. The picked path is never persisted
and never reaches an inference engine — after a pick, the engine still reads
`getModelPath()`, exactly as in production.

`file_picker` is imported from one file only
(`lib/services/debug_model_picker.dart`).

## The native pipeline

Android (`android/app/src/main/kotlin/com/example/setu/asr/`) and iOS
(`ios/Runner/Asr/`) implement the same five stages:

1. **Decode** the WAV (or raw `pcm_s16`) to mono float samples.
2. **Log-mel features** — see below.
3. **Encoder** (`assets/encoder.onnx`) via ONNX Runtime Mobile.
4. **CTC decoder** (`assets/ctc_decoder.onnx`), masked to one language.
5. **Greedy CTC collapse** to text plus a mean-posterior confidence.

RNN-T decoding is deliberately not implemented. The pack ships joint networks
for it, but greedy CTC is one extra matmul and a single pass over the frames,
whereas RNN-T is an autoregressive loop with a 640-wide LSTM per emitted
symbol — several times the latency on a low-end phone, for an accuracy gain the
Human Gate already exists to absorb.

Sessions are cached per pack path and released on `onTrimMemory` (Android) or a
memory warning / backgrounding (iOS).

### The preprocessor

Upstream ships the NeMo `AudioToMelSpectrogramPreprocessor` as TorchScript
(`assets/preprocessor.ts`). Running it on device would mean bundling PyTorch
Mobile *alongside* ONNX Runtime for one spectrogram, so instead the two data
tables inside the archive are lifted out and the arithmetic is reimplemented
natively:

```bash
python3 tools/export_preprocessor.py \
    indic_conformer_model/assets/preprocessor.ts \
    indic_conformer_model/assets/preprocessor.bin
```

The tool needs no PyTorch — it reads the TorchScript zip directly. It emits a
`SETUPREP` v1 blob carrying the analysis window, the mel filterbank, and the
scalar constants, and prints the parameters it recovered:

```text
sample_rate=16000 n_fft=512 hop=160 win=400 n_mels=80 n_freq=257
reflect_pad=256 preemph=0.97 log_zero_guard=2^-24 std_eps=1e-05
```

Two details are easy to get wrong and are called out in both native files: the
window is a **symmetric** (`periodic=False`) Hann, zero-padded to `n_fft`
*centred* as `torch.stft` does; and the `per_feature` normalisation uses the
unbiased `(n - 1)` divisor with `+ std_eps` rather than a clamped std. Both
shift low-energy bins enough to change the decoded token on quiet recordings.

The Kotlin implementation was checked frame-for-frame against a NumPy
transcription of the traced graph (max abs difference ~1e-14).

`preprocessor.bin` must be published alongside the ONNX files; it is listed in
`IndicConformerManifest.v1` and checksum-verified like everything else.

## The channel contract

`MethodChannel('setu/onnx_asr')`, method `transcribe`:

| in | |
| --- | --- |
| `pack_path` | the verified directory from `ModelRepository` |
| `audio_path` | a 16 kHz mono 16-bit WAV, **or** |
| `pcm_s16` | raw little-endian PCM |
| `sample_rate` | defaults to 16000 |
| `language` | primary subtag, e.g. `hi` |

| out | |
| --- | --- |
| `text` | the transcript, empty on failure |
| `confidence` | 0..1, zero on failure |
| `language` | what was actually decoded |
| `error` | null on success, else a code below |
| `duration_ms`, `model_version` | telemetry |

`error` is one of `unavailable`, `model_not_ready`, `low_memory`,
`unsupported_language`, `no_speech_detected`, `too_long`, `corrupt_audio`,
`inference_failed`, `timeout`.

**No exception ever crosses this channel.** `result.error(...)` /
`FlutterError` are never used; `OutOfMemoryError` and `UnsatisfiedLinkError` are
caught explicitly, because those are exactly what a 650 MB graph on a budget
phone produces. The Dart side always receives a value it can route.

### The memory guard

Before building a session, both platforms check free memory and refuse with
`low_memory` if there is not enough:

```text
needed = max(weight_bytes * 1.15 + 160 MB, 320 MB)
```

Android reads `ActivityManager.MemoryInfo.availMem` (and honours `lowMemory`);
iOS reads `os_proc_available_memory()`. ONNX Runtime maps weights and allocates
activations natively, so the Java/Swift heap limit says nothing useful here.
Refusing and routing to manual entry is a much better outcome than the kernel
killing the process mid-assessment.

## Failure handling in triage capture

`VoiceRecordingScreen._processAndContinue` treats any `AsrResult.error` the same
way: one toast naming the cause, then straight to the Human Gate with the form
open and empty. There is deliberately **no silent retry** — a second attempt on
a device that is out of memory or missing the pack fails identically, and the
worker is left watching a spinner during a clinical assessment. The recording is
kept and the reason is recorded on the assessment as `asr_error:<code>` for
traceability.

## The dev bridge

`HttpSpeechToTextService` posts the WAV to `POST {baseUrl}/transcribe`
(multipart: `file`, `language`) and expects
`{ text, confidence, language, error?, duration_ms?, model_version? }`.

It exists so the native pipeline can be diffed against a reference
implementation on a workstation — same audio in, transcripts compared. It is
not a cloud fallback and cannot be selected by a release build.

```bash
flutter run \
  --dart-define=SETU_ASR_BACKEND=http \
  --dart-define=SETU_ASR_BRIDGE_URL=http://10.0.2.2:8000
```

## Mic modes

### Form Mic

Record a short utterance, transcribe locally when the pack is ready, extract
field drafts, let the worker edit/accept/reject them in the Human Gate, then let
the guided questions and rule engine finish. A missing pack falls through to
manual entry.

### Talk Mic

Select `myLanguage` and `otherLanguage` (`hi`, `mr`, `en`), record one side at a
time, show transcript turns. Optional TTS is an injected hook. There is no
`AssessmentSession` reference in `LiveTalkController`, so Talk Mic cannot submit
a clinical decision.

## Distribution

The default catalog points at a public mirror. A deployment can retarget it:

```bash
flutter build apk --dart-define=SETU_ASR_PACK_BASE_URL=https://mirror.example/asr/indicconformer
```

The pack is not listed under `pubspec.yaml` assets and cannot be bundled into
the APK.

## Offline availability

Works offline immediately: manual assessment, deterministic triage, local
encrypted save, referral ticket, outbox, and any already-installed pack.
Requires one-time connectivity only to download the pack. Once ready, inference
is entirely local.

## Still to do

1. Host `preprocessor.bin` alongside the ONNX files on the versioned mirror and
   pin its checksum in `IndicConformerManifest.v1`.
2. Measure encoder latency and peak RSS on a 4 GB device and tune the memory
   threshold against real numbers rather than the current estimate.
3. Diff native transcripts against the FastAPI bridge on a fixed audio set.
4. Add field-level Form Mic buttons to the guided questions.
5. Wire the native TTS hook and test Talk Mic in both directions.
