# Voice and external IndicConformer pack

## Boundaries

```text
AudioRecorderService (16 kHz mono WAV)
              |
          MicRouter
        /           \
   FormVoice      LiveTalk
   Controller     Controller
        |             |
 SpeechToTextService + ModelPackManager
        |
 transcript/confidence draft
        |
 Form only: Human Gate -> confirmed fields -> core_triage
 Talk only: transcript turns + optional TTS (never triage)
```

`core_triage` remains the only source of Red/Yellow/Green. ASR output is never
sent directly to the engine. Form extraction produces `EXTRACTED_UNCONFIRMED`
values and the existing Human Gate is still required before any deterministic
decision.

## External model pack

`ModelPackManager` installs the Hindi-first IndicConformer pack into the app's
private support directory. It streams each file, verifies the pinned SHA-256,
writes a manifest, and atomically promotes the staging directory. The pack is
not listed in `pubspec.yaml` assets and therefore cannot be bundled into the
APK.

States are `NOT_INSTALLED`, `DOWNLOADING`, `READY`, and `FAILED`. A failed,
missing, unsupported, or OOM native inference path returns a typed ASR failure;
the form and Live Talk UI keep manual typing available.

The default catalog points to the external Hugging Face mirror. A deployment
can use a controlled mirror with:

```bash
flutter build apk --dart-define=SETU_ASR_PACK_BASE_URL=https://mirror.example/asr/indicconformer
```

For development or a demo, the worker can use `Settings -> Voice settings ->
Set model folder` (or `Voice pack -> Choose external model folder`). The
folder picker stores only the directory path in `SharedPreferences`; it does
not copy the ONNX files into the APK. The manager validates the required files
and their SHA-256 checksums before showing `READY`. The checked-in
`indic_conformer_model/` directory is already in the expected layout, so its
root folder can be selected directly.

The native ONNX Runtime adapter is behind the `setu/onnx_asr` MethodChannel.
It receives only a private model directory and PCM samples. The app-level
service can be switched with:

```bash
flutter run --dart-define=SETU_USE_ONNX_ASR=true
```

Without that flag, the fixture-backed mock keeps demos and tests usable.

## Mic modes

### Form Mic

Record a short utterance, transcribe locally when the pack is ready, extract
field drafts, let the worker edit/accept/reject them in Human Gate, then let
the existing guided questions and rule engine finish the assessment. A missing
pack falls through to manual entry.

### Talk Mic

Select `myLanguage` and `otherLanguage` (`hi`, `mr`, `en`), record one side at a
time, and show transcript turns. The languages can be swapped. Optional TTS is
an injected hook. No `AssessmentSession` reference exists in
`LiveTalkController`, so Talk Mic cannot submit a clinical decision.

## Current sprint order

1. Host the exact pack files behind a versioned HTTPS mirror and retain the
   checksums in `IndicConformerPackCatalog`.
2. Implement the Android/iOS `setu/onnx_asr` native bridge with an ONNX Runtime
   session cache and a memory guard; return `UNAVAILABLE` on OOM.
3. Exercise pack install, checksum failure, retry, and resume behavior on a
   physical device.
4. Add field-level Form Mic buttons to guided questions; use the same
   `FormVoiceController` and keep the current Human Gate.
5. Add the native TTS hook and test Talk Mic with both language directions.
6. Run Flutter analyze/tests and clinical golden cases before any field trial.

## Offline availability

Works offline immediately: manual assessment, deterministic triage, local
encrypted save, referral ticket, outbox, mock/demo voice flows, and any already
installed model pack. Requires one-time connectivity: downloading or retrying
the external model pack. Once `READY`, native ONNX inference is local and does
not need network access. If the platform `setu/onnx_asr` bridge is not present
yet, the app explicitly falls back to manual entry even when the pack folder
is valid.
