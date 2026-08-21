# Clinical policy — Phase 1

## Status

`imci-mvp-1.0.0` is an implementation draft. Its `clinical_signoff.status` is intentionally `PENDING`. A qualified clinician must review each rule against the current WHO IMCI chart booklet and the applicable state IMNCI adaptation before field use, demonstrations that imply clinical validity, or accuracy claims.

## Scope

The core evaluates children 2–59 months because WHO IMCI is the named clinical basis. Adults, maternal health, neonates under 2 months, diagnosis, prescriptions, dosing, and treatment plans are outside scope.

## Asymmetric-cost policy

Under-triage is treated as more harmful than over-triage. The engine therefore:

- never treats an unconfirmed extraction as a confirmed negative;
- returns `NEEDS_MORE_INFO` when a RED-capable rule cannot be evaluated from unknown data;
- floors an unobtainable RED-capable measurement at `YELLOW` and records the exact missing field;
- honors a worker escalation to `RED` and provides no de-escalation override;
- keeps the rule engine deterministic and explainable.

The expected bias direction is conservative over-referral, not hidden under-triage.

## Decision boundary

The rule engine is the authoritative clinical inference layer. Voice transcription and future ONNX models may fill draft fields, but only `CONFIRMED_BY_WORKER`, `GUIDED_ANSWER`, and `MEASURED` values can influence a rule. No cloud call, generative model, NFHS-5 value, HMIS value, or population prior can alter an individual band.

## Review artefacts

- Rules: `rules/imci-mvp-1.0.0.json`
- Golden vignettes: `docs/clinical/golden-cases.json`
- Pure engine: `packages/core_triage/lib/src/engine.dart`
- Engine tests: `packages/core_triage/test/`

This project is a clinical decision-support and triage aid. It is not a diagnosis and does not replace a doctor or emergency care.
