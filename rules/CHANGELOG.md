# Ruleset changelog

## imci-mvp-1.0.0

- Initial Phase 1 draft.
- Covers general danger signs, cough/difficult breathing, diarrhoea/dehydration, fever, nutrition, composite caution, worker escalation, and follow-up escalation.
- Clinical sign-off: `PENDING`.
- Any threshold or reason change requires a new version and a golden-case diff review.

## Engine semantics change — provably-false rules no longer block

**Date:** 2026-08-21 · **Affects:** `TriageEngine` evaluation, not rule content.

Previously a rule was marked INDETERMINATE whenever any field in its `requires`
list was unknown, *before* its condition was evaluated. That made the engine
demand answers it could not possibly use:

- `DIA-01` requires four dehydration observations, so every child **without**
  diarrhoea was blocked on four irrelevant questions.
- `FEV-02` applies only to 2–3 month infants, so an unmeasured temperature
  floored a 2-year-old at YELLOW even though the rule could never fire.

The evaluator now checks the condition first. If three-valued logic proves the
condition FALSE, the rule is NOT_FIRED regardless of missing inputs — it cannot
fire under any value of them. Anything that could still turn out true evaluates
to UNKNOWN and remains INDETERMINATE, so SI-3 is unchanged.

**Golden-case impact:** `GC-043` ("unobtainable temperature floors yellow")
moved from 24 months to 3 months. At 24 months an unmeasured temperature cannot
change any band and must not floor; at 3 months it can, and must.

`TODO(clinical)`: the reviewer must confirm that not flooring on a rule excluded
by age is the intended reading of the §10.6 asymmetric-cost policy.
