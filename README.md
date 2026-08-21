# Setu — offline tele-triage companion

Setu is a production-oriented Flutter starter for ASHA workers in rural India. It keeps the assessment flow usable without internet: the patient, guided questions, vitals, voice WAV, confirmation gate, deterministic starter triage result, referral note, and sync outbox are all local.

## Run

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run
```

The generated Drift file `lib/features/triage/data/local/app_database.g.dart` is intentionally produced by `build_runner` and should be committed in an application repository.

## Architecture

```text
lib/
  core/                         theme, constants, reusable widgets
  features/
    home/                       home and bottom navigation
    history/                    saved offline cases
    triage/
      domain/                   models and deterministic triage boundary
      data/local/                Drift SQLite schema + outbox
      data/repositories/         domain ↔ local storage mapping
      data/services/             permissions, WAV recording, ASR contracts
      presentation/              guided multi-step worker flow
packages/
  core_triage/                  pure Dart clinical rule engine; no Flutter/IO
rules/
  imci-mvp-1.0.0.json           versioned JSON DSL ruleset, signoff pending
docs/clinical/
  golden-cases.json              60 synthetic vignettes and expected rule IDs
assets/
  models/                       future IndicConformer/ONNX models
  vocab/                        future tokenizer/vocabulary files
```

## Extension points

- `SpeechToTextService` is the ASR boundary. `MockSpeechToTextService` keeps the full flow demoable now; `OnnxSpeechToTextService` documents the future model asset boundary.
- `ClinicalDecisionModel` is the on-device decision boundary. The starter returns a deterministic explainable result from confirmed/guided fields. Do not make a generative model the source of the triage flag.
- Drift has `patients`, `visits`, and `outbox` tables. The visit write and outbox write occur in one transaction. SQLCipher/key management can wrap the Drift connection before deployment with real patient data.
- `TriageDraft.toClinicalJson()` is the structured JSON-like payload for a future validated model adapter.
- `packages/core_triage` is deliberately independent of Flutter, Drift, filesystem, network, clock, and randomness. It implements the Phase 1 rule DSL operators (`eq`, `neq`, `gte`, `gt`, `lte`, `lt`, `in`, `known`, `unknown`, `count_true_at_least`), `all`/`any`/`not`, threshold tables, source projection, missing-data blocking, unobtainable floors, worker escalation, and deterministic explanations.
- `docs/clinical/golden-cases.json` contains 60 synthetic cases. The package test suite checks every case, rule coverage, source-safety, escalation, parser failure, and operator behavior.

## Phase 1 verification

```bash
cd packages/core_triage
dart pub get
dart analyze
dart test --coverage=coverage
```

The ruleset is intentionally marked `clinical_signoff.status = PENDING`. This is an engineering-complete clinical-core draft, not a clinically validated product. A clinician must verify every threshold and reason against the current WHO IMCI/IMNCI material before field or demo use.

## Important clinical status

The triage thresholds and referral copy in `rules/imci-mvp-1.0.0.json` are starter placeholders and require clinical review/sign-off against the project’s intended IMCI ruleset before clinical use. This app is a triage aid, not a diagnosis or replacement for a doctor or emergency care.
