# Clinical sign-off record

## Current status

`PENDING`

The Phase 1 ruleset is an engineering draft. No reviewer, approval date, sensitivity, specificity, accuracy, or real-patient validation claim is recorded here.

## Required review before field/demo use

- [ ] Verify every rule ID and threshold against the current WHO IMCI chart booklet.
- [ ] Verify the applicable state IMNCI adaptation.
- [ ] Decide and record the policy for isolated fast breathing (`RESP-02`).
- [ ] Review the Hindi, Marathi, and English reason/advice wording.
- [ ] Review all 60 synthetic golden vignettes and expected fired rule IDs.
- [ ] Confirm the unobtainable-input floor and worker escalation behavior.
- [ ] Confirm that a RED rule excluded by age (e.g. `FEV-02` in a child over 3
      months) should NOT floor the band when its measurement is unavailable.
      See `rules/CHANGELOG.md`, "Engine semantics change".
- [ ] Review `FEV-03` and `FEV-04`, which do not match §10.4 as written:
      `FEV-03` fires on "feels hot to touch" alone regardless of duration, and
      `FEV-04` fires on the mere presence of cough/diarrhoea rather than on a
      respiratory or dehydration YELLOW rule actually firing.
- [ ] Record reviewer name, date, and approval decision in the ruleset JSON and this file.

Until these checks are complete, the permitted claim is: “The deterministic engine passes 60 synthetic implementation vignettes covering the draft IMCI-derived rule set.”
