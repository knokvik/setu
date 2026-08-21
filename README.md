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
    voice/
      data/                      external model-pack lifecycle
      application/               Form Mic, Live Talk, and mic routing
      presentation/              Live Talk and voice-pack settings
    settings/                    Profile, voice, data/sync, language, and about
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

- `SpeechToTextService` is the ASR boundary. `MockSpeechToTextService` keeps the full flow demoable now; `OnnxSpeechToTextService` uses the external `ModelPackManager` and a platform ONNX Runtime bridge. IndicConformer files are never Flutter assets or APK contents.
- Form Mic transcripts remain drafts until the Human Gate. Live Talk transcripts are conversational only and cannot submit to the triage engine. See [`docs/voice-asr.md`](docs/voice-asr.md).
- The bottom navigation Settings tab contains Profile, Voice settings, Data & sync, Language, and About. Voice settings can validate an external `indic_conformer_model` folder without bundling it into the APK; missing/failed inference always leaves manual entry available.
- `ClinicalDecisionModel` is the on-device decision boundary. The starter returns a deterministic explainable result from confirmed/guided fields. Do not make a generative model the source of the triage flag.
- Drift has `patients`, `visits`, and `outbox` tables. The visit write and outbox write occur in one transaction. SQLCipher/key management can wrap the Drift connection before deployment with real patient data.
- `TriageDraft.toClinicalJson()` is the structured JSON-like payload for a future validated model adapter.
- `packages/core_triage` is deliberately independent of Flutter, Drift, filesystem, network, clock, and randomness. It implements the Phase 1 rule DSL operators (`eq`, `neq`, `gte`, `gt`, `lte`, `lt`, `in`, `known`, `unknown`, `count_true_at_least`), `all`/`any`/`not`, threshold tables, source projection, missing-data blocking, unobtainable floors, worker escalation, and deterministic explanations.
- `docs/clinical/golden-cases.json` contains 60 synthetic cases. The package test suite checks every case, rule coverage, source-safety, escalation, parser failure, and operator behavior.

## Runtime localization

Setu supports English (`en`), Hindi (`hi`), and Marathi (`mr`) at runtime.

- `l10n.yaml` configures Flutter's official `gen-l10n` workflow.
- `lib/l10n/app_*.arb` contains the translation source files.
- `lib/l10n/app_localizations.dart` is the generated-compatible localization API.
- `lib/localization/locale_provider.dart` owns the Riverpod locale state and persists the selected language in `SharedPreferences` under `setu_locale`.
- `lib/localization/language_switcher.dart` is the reusable AppBar language control with native-name/English-name/code search and a selected checkmark.

To add a language:

1. Copy `lib/l10n/app_en.arb` to `app_<code>.arb` and translate every value.
2. Add `Locale('<code>')` to `supportedLanguages` and `AppLocalizations.supportedLocales`.
3. Add the language's native and English names to `supported_languages.dart`.
4. Run `flutter gen-l10n` so the checked-in localization API is regenerated.
5. Run `flutter analyze` and test the language switcher on a real device.

When adding UI text, add an ARB key in all three files, expose it through `AppLocalizations`, and use `AppLocalizations.of(context)` instead of a literal. Clinical rule explanations already carry English/Hindi/Marathi text in `rules/imci-mvp-1.0.0.json`; the deterministic engine receives the selected locale without changing the triage decision.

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
