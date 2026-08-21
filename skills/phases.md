# Phases.md

**Project:** AI-Assisted Offline Tele-Triage for ASHA/PHC Workers
**Derived from:** `architecture.md` v1.2.0 §21, sequenced against the 4-round competition
**Companion docs:** `round1-pitch.md`, `feasibility.md`
**Team:** 4 · **Version:** 1.0.0

---

## 0. How to use this file

This is the execution plan. `architecture.md` says *what* to build and *how it must behave*; this file says *in what order*, *by whom*, and *what "done" means*.

- Every task has an **owner**, an **effort estimate in person-days (pd)**, and a **blocking dependency**.
- A phase is not complete until its **Definition of Done** passes. No partial credit, no "mostly working".
- Tasks marked **[CUT-n]** are on the cut list at priority *n* (§9). Drop them from the bottom when you fall behind.
- Anything not in this file is not in scope. New ideas go to the parked list, not into a sprint.

**Rule of thumb for the whole project:** *the clinical core and the offline path before the voice layer, and the voice layer before the network layer.* Reversing this order is the most common way teams like yours run out of time with nothing demoable.

---

## 1. Roles

Fixed ownership. Each person owns components, not "frontend/backend", so accountability is unambiguous.

| ID | Role | Owns |
|---|---|---|
| **P1** | Product & Clinical | Rule content, IMCI mapping, golden cases, clinical reviewer relationship, lexicon content, UX copy, all localisation |
| **P2** | AI & Mobile | Flutter app, assessment flow, ASR integration, extraction engine, on-device performance |
| **P3** | Systems & Data | Local persistence, sync, backend, database, dashboard, NFHS-5/HMIS ingestion, security |
| **P4** | Delivery | Repo/CI, triage engine implementation, integration, test harness, demo build, scope control, timekeeping |

**Note P4 owns the triage engine.** It is the highest-value, lowest-dependency component — giving it to the delivery lead means it gets built in week 1 while everyone else is still setting up, and it becomes the thing you demo when nothing else is ready.

### 1.1 Capacity assumption

Recalculate with your real numbers before committing:

```
4 people × 3 productive hours/day × 6 days/week ÷ 8 = ~9 person-days per week
```

Core scope is ~70 pd → **roughly 8 working weeks of team capacity.** Plan against that, not against wall-clock optimism.

---

## 2. Phase → Round map

| Phase | Name | Round | Effort | Owner(s) |
|---|---|---|---|---|
| 0 | Skeleton & CI | **Pre-R1** | 3 pd | P4 |
| 1 | Clinical core (rule engine + golden cases) | **Pre-R1** | 8 pd | P4 + P1 |
| — | Pitch artefacts A2/A3/A4 | **Pre-R1** | 4 pd | P2, P1 |
| 2 | Local persistence | **R2** | 7 pd | P3 |
| 3 | Assessment UI — manual path | **R2** | 20 pd | P2 + P1 |
| 4 | Voice layer | **R2** | 10–20 pd | P2 |
| 5a | Backend + sync (minimum) | **R2** | 7 pd | P3 |
| 6a | Dashboard (minimum) | **R2** | 5 pd | P3 |
| 5b | Sync hardening | **R3** | 5 pd | P3 |
| 6b | Dashboard complete | **R3** | 5 pd | P3 |
| 6.5 | Population data (NFHS-5 + HMIS) | **R3** | 4 pd | P3 + P1 |
| 7 | Follow-up loop | **R3** | 6 pd | P2 + P3 |
| 8 | Hardening, localisation, demo | **R4** | 10 pd | All |

**Total ≈ 94–104 pd full scope · ≈ 70 pd core.** The gap is what §9 cuts.

---

## 3. Pre-Round 1 — *"We have already started with the hardest part"*

**Goal:** walk into the pitch with a working clinical engine, not a promise.
**Duration:** 1 week · **Effort:** 15 pd

### Phase 0 — Skeleton & CI · P4 · 3 pd

| # | Task | Effort | Deps |
|---|---|---|---|
| 0.1 | Melos monorepo per `architecture.md` §6.2 — `/app`, `/packages`, `/backend`, `/dashboard`, `/tools` | 0.5 | — |
| 0.2 | `core_model` package: `ClinicalAssessment`, `TriageResult`, enums via freezed (§7.1, §7.3) | 1 | 0.1 |
| 0.3 | GitHub Actions: `dart test` on `/packages`, `flutter analyze` on `/app` | 0.5 | 0.1 |
| 0.4 | Dependency guard: CI fails if `core_triage` pubspec references flutter / dio / drift / dart:io | 0.5 | 0.3 |
| 0.5 | Disclaimer string constants + `docs/clinical-policy.md` stub | 0.5 | — |

**DoD:** CI green on an empty suite; `core_model` compiles; dependency guard demonstrably fails when someone adds Flutter to `core_triage`.

### Phase 1 — Clinical core · P4 (engine) + P1 (content) · 8 pd

| # | Task | Owner | Effort | Deps |
|---|---|---|---|---|
| 1.1 | Rule DSL parser — operators `eq neq gte gt lte lt in known unknown count_true_at_least`, combinators `all any not`, `threshold_table` (§10.2) | P4 | 2 | 0.2 |
| 1.2 | Evaluation algorithm exactly as §10.3 — scope check, input projection, evaluate-all, blocking check, band, floor, override, explanation | P4 | 2 | 1.1 |
| 1.3 | Draft `imci-mvp-1.0.0.json` — rule groups A–F from §10.4, each with `source_ref` | P1 | 2 | 1.1 |
| 1.4 | 20 golden cases: every rule fires once, every rule has a near-miss one unit below threshold | P1 + P4 | 1.5 | 1.3 |
| 1.5 | Wire golden cases into CI as a hard gate | P4 | 0.5 | 1.4, 0.3 |

**DoD:**
- `melos run test:core` passes all 20 cases.
- 100 % branch coverage on rule evaluation.
- `core_triage` has zero Flutter/IO dependencies.
- Engine throws on the SI-2 invariant (a non-GREEN band with no fired rules).
- **A judge can watch the suite run in a terminal.**

### Pitch artefacts · 4 pd

| # | Task | Owner | Effort |
|---|---|---|---|
| A2 | Clickable prototype — 6 screens: record → confirm → questions → vitals → RED result → referral | P2 | 1.5 |
| A3 | ASR spike — any model, any language, one phrase transcribed on a real low-end device, latency recorded in `docs/asr-benchmark.md` | P2 | 1.5 |
| A4 | Architecture diagram + conformance matrix on slides | P1 | 0.5 |
| A5 | Printed one-pager for judges | P1 | 0.5 |

### Round 1 gate — do not present without these

- [ ] Golden-case suite runs green, live
- [ ] Clinical reviewer confirmed, **or** an honest status line prepared
- [ ] Primary language decided (§8 gate)
- [ ] Backend stack decided: Dart Frog or FastAPI
- [ ] ASR rung decided from the A3 spike result
- [ ] Every pitch statistic opened at source, with year on-slide
- [ ] Four full pitch run-throughs completed

---

## 4. Round 2 — *"Proof of intelligence"*

**Claim to prove:** *offline voice → explainable triage → referral → the case reaches a pediatrician.*
**Effort:** ~49 pd (~5 weeks) · **This is the heaviest round. Start immediately after R1.**

### Parallel tracks

```
P2 ──── Phase 3 (UI, manual path) ────────── Phase 4 (voice) ────►
P3 ──── Phase 2 (persistence) ── Phase 5a (backend) ── 6a (dash) ►
P4 ──── integration, test harness, demo build ─────────────────► 
P1 ──── rule review, lexicon, localisation, UX copy ───────────►
```

P2 and P3 must not block each other. P2 codes against repository interfaces P3 defines in week 1; P3 codes against `core_model` which already exists.

### Phase 2 — Local persistence · P3 · 7 pd

| # | Task | Effort | Deps |
|---|---|---|---|
| 2.1 | Drift schema per §7.4: patients, assessments, outbox, followups, sync_state | 1.5 | 0.2 |
| 2.2 | SQLCipher init — key from `flutter_secure_storage`, `PRAGMA cipher_version` startup assertion that refuses to run unencrypted | 1.5 | 2.1 |
| 2.3 | Repository interfaces (the contract P2 codes against — **deliver in week 1**) | 0.5 | 2.1 |
| 2.4 | Append-only enforcement: no update/delete DAO method exists for assessments | 0.5 | 2.1 |
| 2.5 | Outbox write in the same transaction as the domain write | 1 | 2.1 |
| 2.6 | Stepwise `MigrationStrategy`; destructive migration explicitly disabled | 0.5 | 2.1 |
| 2.7 | Tests: in-memory DB, outbox transactionality, kill-mid-flow persistence | 1.5 | 2.5 |

**DoD:** killing the app between "result shown" and "saved" loses nothing; DB unreadable without the key; no code path can update an assessment row.

### Phase 3 — Assessment UI, manual path · P2 + P1 · 20 pd

| # | Task | Owner | Effort | Deps |
|---|---|---|---|---|
| 3.1 | State machine (§6.3) as a freezed sealed union; illegal transitions unrepresentable | P2 | 2 | 0.2 |
| 3.2 | Patient create/select + out-of-scope age routing (SI-6) | P2 | 1.5 | 2.3 |
| 3.3 | Manual symptom entry — chips, not typing | P2 | 2 | 3.1 |
| 3.4 | Mandatory danger-sign questions — one per screen, observable prompt text (§10.5) | P2 + P1 | 3 | 3.1 |
| 3.5 | Vitals capture incl. **respiratory-rate tap counter with 60 s timer** | P2 | 2.5 | 3.1 |
| 3.6 | `NOT_AVAILABLE` path for unobtainable vitals → YELLOW floor (§10.7) | P2 | 1 | 3.5 |
| 3.7 | Result screen: band → reasons → next steps, icon + text never colour alone | P2 | 2 | 3.1 |
| 3.8 | Worker escalation override (SI-4), with no de-escalation path anywhere | P2 | 0.5 | 3.7 |
| 3.9 | Two-tier referral note generator (§11.2) in `core_referral` | P2 | 2 | 0.2 |
| 3.10 | Design system: 56 px targets, 18 sp body, offline chip always visible | P2 | 1.5 | — |
| 3.11 | ARB localisation scaffolding + all strings in one language | P1 | 2 | 3.7 |

**DoD (the round's floor — protect this above everything):**
> **A complete RED case can be produced end-to-end in airplane mode with no ASR at all, and saved.**

Once this passes, you have a demoable product regardless of what happens to the voice layer.

### Phase 4 — Voice layer · P2 · 10–20 pd (high variance)

| # | Task | Effort | Deps |
|---|---|---|---|
| 4.1 | `AsrEngine` interface + `FakeAsrEngine` + `NullAsrEngine` (§8.2) | 1 | — |
| 4.2 | Native Kotlin module: `AudioRecord` 16 kHz PCM16, VAD trim, 45 s cap | 2 | — |
| 4.3 | Pigeon interface `/pigeons/asr_api.dart`, audio as `Uint8List` | 1 | 4.2 |
| 4.4 | ONNX Runtime integration + model load with checksum | 3–8 | 4.3 |
| 4.5 | **Feature-extraction parity check** — validate on-device log-mel against the Python reference before trusting any transcript | 2 | 4.4 |
| 4.6 | Confidence routing per §8.3, incl. fallback to manual below 0.50 | 1 | 4.4 |
| 4.7 | Lexicon `lexicon.*.json` — all concepts in §9.3, native-speaker written | P1, 3 | — |
| 4.8 | Extractor: normalise, n-gram match, **bidirectional negation scope**, duration normalisation | 3 | 4.7 |
| 4.9 | Confirmation screen (§9.6) — value + highlighted source phrase + accept/reject/edit | 2 | 4.8, 3.1 |
| 4.10 | Extraction tests: ≥ 40 transcripts per language incl. negation and code-mix | P1, 1.5 | 4.8 |

**Gate at day 2 of 4.4:** no transcript on a real device → drop an ASR rung (`feasibility.md` §3.2) and keep the harder path in parallel.

**DoD:** `NullAsrEngine` proves the fallback path; benchmark numbers recorded; an unconfirmed extracted field is provably invisible to the engine (SI-5 test).

### Phase 5a — Backend & sync, minimum · P3 · 7 pd

| # | Task | Effort |
|---|---|---|
| 5a.1 | Postgres schema §13.4 + migrations; no UPDATE/DELETE grant on assessments/audit_log | 1.5 |
| 5a.2 | Auth: login, JWT with role claims, Argon2id | 1.5 |
| 5a.3 | `POST /sync/batch` with idempotency on `assessment_id` — duplicate returns the original | 2 |
| 5a.4 | Outbox drain client: connectivity-triggered foreground path first | 1.5 |
| 5a.5 | Backoff 30 s → 24 h with ±20 % jitter | 0.5 |

**DoD:** kill the server mid-sync — no duplicates, no loss, queue drains on recovery.

### Phase 6a — Dashboard, minimum · P3 · 5 pd

| # | Task | Effort |
|---|---|---|
| 6a.1 | Login + role guard | 1 |
| 6a.2 | Queue: RED first, then oldest first within band | 1.5 |
| 6a.3 | Case detail incl. **negative danger-sign answers** and limitations block | 2 |
| 6a.4 | Mark reviewed | 0.5 |

### Round 2 demo script

1. Airplane mode on, visible.
2. Voice input in the primary language.
3. Confirmation screen — **correct one field deliberately**, to show the human gate is real.
4. Danger-sign questions, vitals with the RR counter.
5. 🔴 RED with the rule and the number.
6. Referral note — read the action header aloud.
7. Show it saved, still offline. *"Pending: 1."*
8. Connectivity on → syncs → appears top of the doctor's queue.
9. Open the case, mark reviewed.

### Round 2 cut line

If behind at T-5 days: cut **[CUT-1]** ML model, **[CUT-2]** SMS mode, **[CUT-3]** server-side verification, and demo voice on a clean pre-recorded phrase. **Never** cut the Phase 3 DoD or the golden-case suite.

---

## 5. Round 3 — *"Proof of system"*

**Claim to prove:** *the case survives intermittent connectivity, the loop closes, and the named datasets do real work.*
**Effort:** ~20 pd (~2.5 weeks)

### Phase 5b — Sync hardening · P3 · 5 pd

| # | Task | Effort |
|---|---|---|
| 5b.1 | `GET /sync/pull` with server-generated cursor | 1 |
| 5b.2 | Clock-skew detection: store both times, order by `received_at`, flag > 10 min drift | 1 |
| 5b.3 | Duplicate-patient fuzzy match → flag for admin, **never auto-merge** | 1.5 |
| 5b.4 | Permanent-failure "Needs attention" list — nothing silently dropped | 1 |
| 5b.5 | Server-side triage verification (§13.5) — import `core_triage` **[CUT-3]** | 0.5 |

### Phase 6b — Dashboard complete · P3 · 5 pd

Patient timeline · request-more-info · overdue ageing markers on unreviewed REDs · caution banners for `clock_skew` / `ruleset_unknown` / `verified=false` / `escalated_by_worker` / `floored_by` · clinician agreement capture (§15.3).

### Phase 6.5 — Population data · P3 + P1 · 4 pd

| # | Task | Owner | Effort |
|---|---|---|---|
| 6.5.1 | `tools/popdata` ingestion for pilot districts, every record carrying source URL + retrieval date | P3 | 1.5 |
| 6.5.2 | `district-profiles.json` bundled; adaptive prompt boosts | P2 | 1 |
| 6.5.3 | `/analytics` page — coverage ratio, expected vs observed, **care-seeking gap**, seasonality | P3 | 1 |
| 6.5.4 | Module test proving no NFHS-5/HMIS value can reach `core_triage` (SI-11) | P4 | 0.5 |

**DoD:** every number on the analytics page traces to a government source URL and date. Missing indicators render blank, never imputed.

### Phase 7 — Follow-up loop · P2 + P3 · 6 pd

Create follow-up from a case · pull to device · local notification and home-screen pin · `encounter_type = FOLLOW_UP` assessment with previous band shown read-only · completion links back and closes the server-side task · CMP-03 rule (follow-up where previous band was RED and no improvement → RED).

### Round 3 demo script

Assessment offline → airplane mode off → sync → doctor reviews → schedules follow-up → **follow-up appears on the ASHA phone** → reassessment → both visits on one patient timeline → analytics page showing the care-seeking gap.

---

## 6. Round 4 — *"Proof of impact"*

**Claim to prove:** one continuous story, live, offline.
**Effort:** ~10 pd (~1.5 weeks) · **Feature freeze 5 days before. No exceptions.**

### Phase 8 — Hardening & demo · all · 10 pd

| # | Task | Owner | Effort |
|---|---|---|---|
| 8.1 | Localisation pass — every string in all shipped languages, reviewed by a native speaker | P1 | 2 |
| 8.2 | Clinical sign-off finalised; ruleset status flipped to `APPROVED`, reviewer named | P1 | 1 |
| 8.3 | Golden cases expanded to 60, covering every rule + near-miss + boundary + blocking path | P1 + P4 | 2 |
| 8.4 | Performance pass on the reference device against §19 budgets | P2 | 1.5 |
| 8.5 | Security pass — FLAG_SECURE, allowBackup off, log-redaction CI grep, TLS-only | P3 | 1 |
| 8.6 | `demoSafe` build flavour + seeded DB + recorded audio fallback | P4 | 1 |
| 8.7 | **§11.4 referral acceptance test** — show a doctor only the action header; fix the template if a question remains | P1 | 0.5 |
| 8.8 | Full E2E airplane-mode rehearsal ×5, including the failure path | All | 1 |

### The one continuous demo

Airplane mode → Marathi voice → confirm → questions → vitals → 🔴 RED with reason → referral note → saved offline → connectivity returns → syncs → doctor's queue → case review → follow-up scheduled → arrives on the ASHA phone → reassessment.

**Include the GREEN seed case.** Showing the system doesn't cry wolf is what makes the RED credible to a clinical judge.

---

## 7. Dependency graph

```
Phase 0 ──► Phase 1 ──────────────────────────────► (demo asset from week 1)
   │            │
   │            ▼
   └──► Phase 2 ──► Phase 3 ──► Phase 4 ──► Phase 7
             │         │           │           ▲
             └────► Phase 5a ──► 6a ──► 5b/6b ─┘
                        │
                        └──► Phase 6.5
```

**Critical path:** 0 → 2 → 3 → 4. Phase 3's DoD is the safety floor for the entire project.
**Never on the critical path:** Phase 1 (front-loaded), 6.5, and all cut-list items.

---

## 8. Decision gates

| By | Decision | Default if undecided | Owner |
|---|---|---|---|
| Week 1 | Primary language | Hindi | P1 |
| Week 1 | ASR rung | Drop to an easier engine, pursue IndicASR in parallel | P2 |
| Week 1 | Backend: Dart Frog or FastAPI | Dart Frog | P3 |
| Week 2 | Clinical reviewer confirmed | Escalate; mark ruleset `PENDING` and say so publicly | P1 |
| R2 start | Repository interfaces published to P2 | Blocks Phase 3 — treat as urgent | P3 |
| R2 T-5d | Round 2 cut line applied | Cut to line 3 | P4 |
| R3 start | Which extensions survive | Cut everything below line 3 | P4 |
| R4 T-5d | Feature freeze | Freeze regardless of state | P4 |

---

## 9. Cut list

Cut from the bottom when behind. **Decide now, not at 2 a.m. before a round.**

| # | Item | Cost of cutting |
|---|---|---|
| CUT-1 | ML second-opinion model (§10.10) | None — demo sparkle, no clinical value |
| CUT-2 | SMS-degraded referral mode | A differentiator, nothing structural |
| CUT-3 | Server-side triage verification | A talking point. Nearly free under Dart Frog, so only cut under Python |
| CUT-4 | Cert pinning, device revoke, retention purge | Say "designed, not implemented" — an honest answer |
| CUT-5 | Follow-up loop → mock on the dashboard | Weakens the R3 story. Only if forced |
| CUT-6 | Second language | Ship one language end-to-end rather than two badly |
| CUT-7 | NFHS-5/HMIS analytics | **Resist** — named dataset requirement. Keep the 1-day version even if ugly |

**Never cut:** the rule engine · the golden-case suite · encrypted append-only persistence · the reason shown with every band · demo rehearsal time.

---

## 10. Weekly cadence

| When | Ritual | Duration |
|---|---|---|
| Monday | Sprint plan against this file. Anything not listed here needs an explicit scope decision | 30 min |
| Daily | Standup: done / next / blocked. Blocked > 24 h escalates to P4 | 10 min |
| Wednesday | Integration checkpoint — **no branch older than 3 days** | 1 h |
| Friday | Demo whatever exists to each other, in airplane mode | 30 min |
| Round T-7d | Freeze features, switch to rehearsal and bug-fixing | — |

**The Friday demo is the most valuable ritual here.** Teams that only integrate before a round discover their integration problems with no time to fix them.

---

## 11. Progress tracker

Copy into your issue tracker; one line per phase.

```
[ ] P0  Skeleton & CI                    P4   3pd   ░░░░░  Pre-R1
[ ] P1  Clinical core + golden cases     P4/P1 8pd  ░░░░░  Pre-R1
[ ] A   Pitch artefacts                  P2/P1 4pd  ░░░░░  Pre-R1
[ ] P2  Local persistence                P3   7pd   ░░░░░  R2
[ ] P3  Assessment UI (manual path)      P2/P1 20pd ░░░░░  R2  ◄ SAFETY FLOOR
[ ] P4  Voice layer                      P2   10-20 ░░░░░  R2  ◄ HIGHEST RISK
[ ] P5a Backend + sync (min)             P3   7pd   ░░░░░  R2
[ ] P6a Dashboard (min)                  P3   5pd   ░░░░░  R2
[ ] P5b Sync hardening                   P3   5pd   ░░░░░  R3
[ ] P6b Dashboard complete               P3   5pd   ░░░░░  R3
[ ] P6.5 Population data                 P3/P1 4pd  ░░░░░  R3
[ ] P7  Follow-up loop                   P2/P3 6pd  ░░░░░  R3
[ ] P8  Hardening & demo                 All  10pd  ░░░░░  R4
```

---

## 12. Standing instruction

Build the clinical core and the offline path first, the voice layer second, the network layer last. If a change would make the triage decision faster, prettier, or more impressive but less explainable — **do not make it.** Explainability is the product.
