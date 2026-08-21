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
- [ ] Record reviewer name, date, and approval decision in the ruleset JSON and this file.

Until these checks are complete, the permitted claim is: “The deterministic engine passes 60 synthetic implementation vignettes covering the draft IMCI-derived rule set.”
