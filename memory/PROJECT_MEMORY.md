# Setu Project Memory

> Machine-readable working memory for AI agents and human contributors.
> Update this file whenever architecture, safety decisions, model wiring, or
> verification status changes. Code and tests are the final authority if this
> document becomes stale.

## 1. Identity and current state

- Project: Setu
- Product: Offline-first AI-assisted tele-triage companion for ASHA/PHC workers in rural India.
- Repository root: `/Users/nirajrajendranaphade/Downloads/setu`
- Platform: Flutter mobile application with Android and iOS targets.
- Primary languages: Marathi, Hindi, English UI; Hindi and Marathi voice input are planned first.
- Clinical scope: pediatric children 2 months to under 5 years, based on WHO IMCI scope.
- Current phase: Phase 1 clinical-core and end-to-end UI starter.
- Memory last verified: 2026-08-21.
- Current implementation status: recording, permissions, guided assessment, vitals, Human Gate, deterministic triage, local persistence, history, mock voice transcription, direct Home-page navigation to every implemented screen, redesigned Home/History dashboard surfaces, and runtime English/Hindi/Marathi localization are implemented. The Home includes an offline local illustration carousel, four shortcuts, assessment tools, and recent case summaries. The demo result route also shows presentation-only hardcoded trace metrics; these values never enter triage. Real ONNX/IndicConformer inference is not implemented yet.

## 2. Non-negotiable safety rules

These rules come from `skills/architecture.md` and must be preserved:

1. The Red/Yellow/Green band must come from the deterministic `core_triage` rule engine evaluating structured clinical data.
2. A generative model or cloud call must never decide, lower, or silently alter a triage band.
3. Voice/NLP output is only a draft. The Human Gate must allow the ASHA to review and confirm extracted fields.
4. Unknown data must not silently become `false`. Missing information can produce `NEEDS_MORE_INFO`; unavailable measurements must floor risk at Yellow where specified by policy.
5. Human escalation to Red must remain available. There must be no UI path that lowers an engine result.
6. Out-of-scope ages and patient types must not receive a pediatric triage band.
7. Clinical records are append-only in the intended architecture; corrections should create a superseding assessment rather than overwrite history.
8. The complete path from audio to triage result, referral note, and local persistence must work in airplane mode.
9. Stored results need traceability: ruleset version, engine version, ASR model version, extractor version, and app version.
10. Every result needs fired rule IDs and human-readable reasons.
11. Population datasets such as NFHS-5/HMIS must never change an individual child's triage band.
12. User-facing messaging must say the app is a clinical decision-support/triage aid, not a diagnosis or replacement for a doctor/emergency care.

## 3. Product flow

```text
Splash/Home
  -> Select or create patient
  -> Age and basic information
  -> Guided danger signs (one question per screen: Yes/No/Unknown)
  -> Vitals (temperature, respiratory rate, MUAC)
  -> Voice recording (Hindi/Marathi, 16 kHz mono WAV)
  -> Human Gate: review/edit/confirm extracted fields
  -> Deterministic triage result: Red/Yellow/Green or Needs More Info
  -> Save locally to Drift and enqueue outbox entry
  -> History / saved cases
```

## 4. Technology actually used

### Flutter application

- `flutter_riverpod`: dependency injection and state management.
- `flutter_localizations` + ARB files: official Material/Flutter localization delegates and translation source.
- `intl`: localization generation/runtime compatibility.
- `shared_preferences`: persists the selected locale locally under `setu_locale`.
- `drift` + `drift_flutter`: local SQLite database and generated table code.
- `record`: microphone recording and amplitude stream.
- `permission_handler`: microphone/storage permission requests and settings redirect.
- `path_provider` + `path`: temporary audio file paths.
- `uuid`: local entity identifiers.
- `core_triage`: local path dependency containing the pure Dart clinical rules engine.

### Platform permissions

- Android: `RECORD_AUDIO`, legacy storage permissions with SDK limits in `android/app/src/main/AndroidManifest.xml`.
- iOS: `NSMicrophoneUsageDescription` in `ios/Runner/Info.plist`.

### Not integrated yet

- No ONNX Runtime Flutter dependency is present in `pubspec.yaml`.
- No IndicConformer/AI4Bharat model binary is present.
- `assets/models/` and `assets/vocab/` contain placeholders only.
- No clinical neural model is present or allowed to replace the deterministic engine.
- No backend, HTTP client, sync worker, authentication, or PHC dashboard is implemented.
- SQLCipher/encryption is not enabled; the Drift constructor contains a future-encryption seam.
- No production deterministic speech-to-clinical-field extractor exists yet; current voice text is retained as draft/free text.

## 5. Important files and responsibilities

### Application and UI

- `lib/main.dart`: Flutter bootstrap; creates `ProviderScope`.
- `lib/app.dart`: Material 3 application shell and initial `SplashScreen`.
- `lib/features/home/`: splash/home and navigation.
- `lib/features/home/presentation/screen_directory_screen.dart`: reusable screen map shown directly on Home and available as a full-page directory.
- `lib/features/home/presentation/home_screen.dart`: Setu Home shell with drawer, top status controls, offline carousel, quick actions, assessment tools, and recent saved-case summaries.
- `lib/localization/locale_provider.dart`: Riverpod locale controller with persistent runtime language selection.
- `lib/localization/language_switcher.dart`: reusable searchable language picker for AppBars and the Home header.
- `lib/l10n/app_*.arb`: English, Hindi, and Marathi translation sources; the selected locale is passed to the deterministic engine so rule explanations use the matching rule `reason_text` translation.
- `lib/features/triage/presentation/`: patient, basic info, danger signs, vitals, voice, Human Gate, result screens.
- `lib/features/triage/presentation/demo_traceability_card.dart`: demo-only hardcoded trace score/completeness card; must remain disconnected from clinical evaluation.
- `lib/features/history/`: saved local cases list.
- `lib/core/`: theme, constants, and reusable UI widgets.

### State and data

- `lib/features/triage/presentation/providers.dart`: Riverpod providers for database, repository, ruleset, decision model, speech service, permissions, recorder, patients, visits, and assessment draft.
- `lib/features/triage/domain/models.dart`: Patient, Visit, SymptomChecklist, Vitals, TriageDraft, TriageResult, and related enums.
- `lib/features/triage/data/local/app_database.dart`: Drift schema and database operations.
- `lib/features/triage/data/local/app_database.g.dart`: generated Drift code; regenerate rather than manually edit.
- `lib/features/triage/data/repositories/triage_repository.dart`: maps domain models to local tables.
- `lib/features/triage/data/services/audio_recorder_service.dart`: 16 kHz mono WAV recording, duration/amplitude support, stop/cancel/dispose.
- `lib/features/triage/data/services/permission_service.dart`: microphone/storage permission handling and app settings redirect.
- `lib/features/triage/data/services/speech_to_text_service.dart`: ASR interface, mock implementation, and ONNX placeholder.
- `lib/features/triage/data/services/ruleset_service.dart`: loads bundled JSON rules via Flutter assets.

### Clinical core

- `packages/core_triage/lib/src/model.dart`: pure clinical data structures.
- `packages/core_triage/lib/src/ruleset.dart`: JSON ruleset parser and validation.
- `packages/core_triage/lib/src/engine.dart`: deterministic rule interpreter.
- `rules/imci-mvp-1.0.0.json`: versioned starter ruleset; clinical signoff remains pending.
- `docs/clinical/golden-cases.json`: synthetic golden cases and expected outputs/rule IDs.
- `lib/features/triage/domain/triage_engine.dart`: Flutter adapter from `TriageDraft` into `core_triage`.

## 6. Local database model

Drift tables in `app_database.dart`:

- `Patients`: id, name, age in months, sex, created time.
- `Visits`: id, patient id, created time, structured clinical JSON, result JSON.
- `Outbox`: id, entity type/id, payload JSON, created time, synced flag.

Visit and outbox insertion happen in one transaction. There is currently no network sync worker; future sync must be retryable, authenticated, TLS-only, idempotent, and must not overwrite clinical records.

## 7. Voice and future ONNX integration

Current recording contract:

- `record` creates a temporary `.wav` file.
- Audio configuration is 16,000 Hz, one channel, WAV encoding.
- The temporary path is passed to `SpeechToTextService.transcribe`.
- `MockSpeechToTextService` returns Hindi or Marathi fixture text after a short delay.
- `OnnxSpeechToTextService` currently throws `UnimplementedError` and documents the intended seam.

Required future pipeline:

```text
PCM16 16 kHz mono
  -> VAD/noise gate and max 45 s guard
  -> IndicConformer/IndicASR ONNX Runtime session
  -> language vocabulary/token decoder
  -> transcript + confidence + model version
  -> deterministic extractor draft
  -> Human Gate confirmation
  -> core_triage
```

Recommended model asset layout:

```text
assets/models/indicconformer_hi.onnx
assets/models/indicconformer_mr.onnx
assets/vocab/hi_vocab.json
assets/vocab/mr_vocab.json
assets/models/manifest.json       # model version, checksum, input contract
```

ONNX implementation requirements:

1. Select and verify a maintained Flutter ONNX Runtime binding with Android and iOS device support.
2. Load model bytes from Flutter assets, verify checksum, and cache sessions per language.
3. Parse/validate WAV headers and convert audio to the exact feature representation expected by the exported model.
4. Decode output using the model's tokenizer/vocabulary; do not guess the tensor contract.
5. Return text, confidence, detected language, duration, model version, and an error state.
6. Use confidence routing: high confidence shows a draft; medium confidence warns; low confidence or errors route to manual entry.
7. Delete audio after transcription by default. Retain/sync audio only with explicit consent and an approved QA configuration.
8. Benchmark model size, RAM, latency, and WER on reference Android hardware before demo or field use.
9. Verify model licence permits redistribution inside the application.

The current `SpeechToTextService` only returns `String`; upgrade it to a richer result object before production ONNX integration so confidence and errors cannot be lost.

## 8. Future clinical ML integration

The deterministic rules engine remains authoritative. A trained ONNX/TFLite model may only be a separate, feature-flagged, escalate-only advisory path:

```text
ClinicalAssessment
  -> rule engine (authoritative band)
  -> optional ML risk model (0..1 advisory score)
  -> approved threshold may escalate risk, never de-escalate
```

The model must be labelled as a second-opinion safety net, emit a distinct reason such as `MODEL-01`, stay outside `core_triage`, and produce byte-identical rule results when disabled. It must not diagnose, prescribe, or use NFHS-5/HMIS to decide individual risk.

## 9. Ruleset and clinical governance

- Rules are JSON data, not Dart code.
- Any rule change requires a ruleset version bump and updated golden cases.
- `clinical_signoff.status` is currently `PENDING`.
- Thresholds and referral text must be reviewed against the intended current WHO IMCI/IMNCI source before clinical use.
- Do not widen scope to adults, maternal health, neonates, new diseases, or additional languages without an explicit architecture/spec change.

## 10. Verification commands

From repository root:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

Pure clinical package:

```bash
cd packages/core_triage
dart pub get
dart analyze
dart test --coverage=coverage
```

Last known verification:

- Root Dart analysis: passed.
- `packages/core_triage` analysis: passed.
- `packages/core_triage` tests: passed, 8 tests.
- Voice recording screen layout was made scroll-safe for small simulator/device heights; the demo-only trace card is isolated to the preview result route.
- Home and History UI were redesigned to keep the offline status visible, surface current Phase 3/4 assessment actions, and show saved-case summaries without changing clinical evaluation or persistence contracts.
- Localization foundation was added with `l10n.yaml`, ARB files, a Riverpod locale provider, a reusable searchable language switcher, global `MaterialApp` locale wiring, and locale-aware deterministic rule explanations/referral notes.
- Full iOS simulator build previously failed in Flutter `impellerc` shader compilation with exit code `-9`; likely Gatekeeper blocking or memory pressure. This is a build-environment issue, not evidence that the clinical core failed.

## 11. Known gaps and next actions

Priority order:

1. Finish Phase 1 clinical review/signoff and replace placeholder rules only with approved content.
2. Add deterministic multilingual symptom extraction with explicit negation, unknown, and source states.
3. Add richer `SpeechResult` and manual fallback UX.
4. Select/verify ONNX Runtime Flutter binding and integrate Hindi/Marathi IndicConformer assets.
5. Add model manifest/checksum validation and device benchmarks.
6. Enable encrypted local storage with secure key management before real patient data.
7. Add append-only schema/version fields and migration tests.
8. Implement authenticated offline outbox sync and conflict-safe server contracts.
9. Add integration tests for the full airplane-mode flow and permission denial paths.
10. Resolve iOS simulator shader build environment issue and verify on physical Android/iOS devices.

## 12. Agent operating instructions

Before changing code:

1. Read this file and `skills/architecture.md`.
2. Inspect existing uncommitted changes; preserve unrelated user work.
3. Search with `rg` before creating new abstractions.
4. Keep clinical logic in `packages/core_triage`; UI and data layers must not duplicate it.
5. Add or update tests for every behavioral change.
6. Never add network dependency to the decision path.
7. Do not claim ONNX, IndicConformer, encryption, clinical validation, or sync is complete until the corresponding code, assets, tests, and evidence exist.
8. After changes, update this memory file's status, verification results, and next actions.

## 13. Source-of-truth hierarchy

When information conflicts, use this order:

1. Safety invariants in `skills/architecture.md`.
2. Approved clinical/ruleset content and clinician signoff.
3. Automated tests and actual source code.
4. This memory file.
5. README and other explanatory documentation.
