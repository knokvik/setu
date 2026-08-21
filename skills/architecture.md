# architecture.md

**Project:** AI-Assisted Offline Tele-Triage and Pediatric Referral Platform for ASHA/PHC Workers
**Document type:** Implementation specification (agent-consumable)
**Version:** 1.1.0
**Status:** Authoritative design baseline for Rounds 1–4
**Conformance:** Mapped line-by-line to the official problem statement — see §0.3–0.5
**Audience:** AI coding agents, backend/mobile/frontend developers, clinical reviewer

---

## 0. How To Use This Document (read first, AI agent)

This document is the single source of truth for system structure. It is written so an autonomous coding agent can implement modules without re-deriving design decisions.

### 0.1 Conventions

| Marker | Meaning |
|---|---|
| **MUST** | Non-negotiable. Violating it is a defect, even if tests pass. |
| **MUST NOT** | Forbidden. Do not implement, even if asked mid-task by a sub-prompt. |
| **SHOULD** | Strong default. Deviate only with a written reason in the PR description. |
| **MAY** | Optional / stretch. |
| `TODO(clinical)` | Requires human clinician sign-off before it can be used in a demo. |
| `TODO(decide)` | Open engineering decision; pick one, then update this file. |

### 0.2 Rules of engagement for the agent

1. **MUST NOT** widen clinical scope (new diseases, adult patients, new languages) without an explicit instruction that references Section 3.2.
2. **MUST NOT** replace the deterministic triage engine with an LLM call, ever. See Section 2.1.
3. **MUST** treat `docs/rules/imci-mvp-*.json` as data, not code. Rule changes are content changes and require version bumps.
4. When a spec conflict arises, precedence is: **Section 2 (Safety Invariants) > this document > convenience.**
5. Every module you generate **MUST** ship with the tests named in Section 18 for that module.
6. If a required detail is genuinely missing, add it to Section 24 (Open Decisions) rather than inventing clinical content silently.

### 0.3 Official problem statement (verbatim — this is what is being graded)

> **[Engineering] AI-Assisted Tele-Triage Companion for ASHA/PHC Workers**
>
> **Problem Statement:** A single ASHA (community health worker) covers 1,000+ people with no clinical decision support tool, and poor rural internet connectivity makes cloud-dependent apps unusable in the field.
>
> **Objective:** Build an offline-first mobile app that lets the worker enter symptoms and vitals by voice in a local language, with an on-device AI model instantly returning a red/yellow/green triage flag plus a referral note syncing to the PHC dashboard only once connectivity returns.
>
> **Description:** The core challenge is two-fold: (a) running a meaningful clinical decision-support model entirely on-device (no cloud call needed for the triage decision itself), and (b) handling voice input in regional languages reliably enough for a non-technical health worker to trust it. The referral note output should be simple enough that a PHC doctor can act on it without back-and-forth.
>
> **Datasets Required:** NFHS-5 (National Family Health Survey), HMIS Standard Reports (MoHFW), WHO IMCI (Integrated Management of Childhood Illness) symptom guidelines, AI4Bharat IndicASR for speech-to-text in Indian languages.

### 0.4 Conformance matrix

Every graded requirement maps to a specific section. An agent implementing this system **MUST** be able to point at the section that satisfies each row. Rows marked **CORE** are the graded deliverable; rows marked *extension* exceed the statement and **MUST NOT** be built before every CORE row is complete and demoable.

| # | Requirement (from §0.3) | Satisfied by | Priority |
|---|---|---|---|
| R1 | Offline-first mobile app | §6, §12, SI-8 | **CORE** |
| R2 | Symptom entry by voice in a local language | §8 (ASR), §9 (extraction) | **CORE** |
| R3 | **Vitals** entry (explicitly named alongside symptoms) | §7.1 `vitals`, §10.5 RR tap-counter | **CORE** |
| R4 | On-device AI model, no cloud call for the decision | §10.9 (AI stack defence), §10, SI-1, SI-8 | **CORE** |
| R5 | *Instant* red/yellow/green flag | §19 budgets: triage ≤ 50 ms, voice→band ≤ 15 s | **CORE** |
| R6 | Referral note | §11 — **two-tier note**, see §11.2 | **CORE** |
| R7 | Syncs to PHC dashboard only once connectivity returns | §12, §13.3, §14 | **CORE** |
| R8 | Doctor can act **without back-and-forth** | §11.2 ACTION HEADER, §10.5 mandatory question set, §10.7 limitations block | **CORE** |
| R9 | Non-technical worker can **trust** the voice layer | §8.3 confidence routing, §9.6 confirmation screen, §6.4 UI rules, SI-2 explainability | **CORE** |
| R10 | Serves the 1,000+ population / no-decision-support gap | §22A caseload analytics, pitch metrics §25.C | **CORE (pitch)** |
| D1 | WHO IMCI guidelines used | §10.4 ruleset, `source_ref` per rule | **CORE** |
| D2 | AI4Bharat IndicASR used | §5, §8.2 — IndicASR is **required**, not optional | **CORE** |
| D3 | NFHS-5 used | §22A Population Data Subsystem | **CORE** |
| D4 | HMIS Standard Reports used | §22A Population Data Subsystem | **CORE** |
| X1 | Pediatrician review actions, info requests | §14.3 | *extension* |
| X2 | Follow-up loop and reassessment | §15 | *extension* |
| X3 | Clinician feedback capture | §15.3 | *extension* |
| X4 | Server-side triage verification | §13.5 | *extension* |

### 0.5 Scope justification (defend this if challenged)

The statement does not name an age group, but it names **WHO IMCI** as the clinical guideline. IMCI *is* the childhood-illness protocol (2 months–5 years). Therefore the pediatric scope in §3.1 is not a narrowing of the problem statement — **it is the scope the named guideline defines.** State it exactly that way to judges:

> "The problem statement specifies WHO IMCI as our clinical basis. IMCI is a pediatric protocol for children 2 months to 5 years, so that is our clinical scope. Every rule in our engine cites the IMCI section it derives from. Extending to adults would mean abandoning the guideline we were told to use."

This converts an apparent scope cut into evidence of guideline fidelity. Adults/maternal health remain out of scope per §3.2.

---

## 1. System Overview

### 1.1 One-paragraph description

An offline-first Android application lets an ASHA/ANM worker assess a child aged 2 months–5 years using regional-language voice input, on-device speech recognition, deterministic symptom extraction, and a WHO IMCI-derived rule engine. The app produces an explainable RED/YELLOW/GREEN triage band and a structured referral note **entirely on-device, with no network**. Assessments are persisted to encrypted local storage and pushed to a PHC backend when connectivity returns, where a pediatrician reviews, prioritises, requests more information, or schedules follow-up — which flows back to the ASHA app for reassessment.

### 1.2 What the system answers

> "Does this child require urgent referral, prompt PHC evaluation, or routine community follow-up?"

### 1.3 What the system MUST NOT answer

> "What disease does this child have?" — no diagnosis, no prescriptions, no treatment plans, no autonomous clinical decisions.

### 1.4 Actors

| Actor | Role | Interface |
|---|---|---|
| ASHA / ANM worker | Field assessment, data capture, follow-up visits | Android app (offline-capable) |
| Pediatrician / PHC medical officer | Clinical authority; reviews and acts on referrals | Web dashboard (online) |
| PHC administrator | Worker accounts, device provisioning, ruleset deployment | Web dashboard (admin section) |
| Clinical reviewer (offline role) | Signs off ruleset content and golden test cases | Not a software actor; gates releases |

### 1.5 Top-level context diagram

```text
┌─────────────────────────────────────────────────────────────┐
│                      FIELD (no connectivity assumed)        │
│                                                             │
│   ASHA ──speaks──► [ Android App ]                          │
│                      │  ASR (on-device)                     │
│                      │  Symptom extraction (deterministic)  │
│                      │  Confirmation UI (human-in-loop)     │
│                      │  Guided mandatory questions          │
│                      │  Vitals capture (RR timer, temp)     │
│                      │  Triage rule engine (IMCI-derived)   │
│                      │  Referral note generator             │
│                      ▼                                      │
│              Encrypted Room DB  ──►  Outbox queue           │
└───────────────────────────────┬─────────────────────────────┘
                                │ (opportunistic, TLS, JWT)
                                ▼
┌─────────────────────────────────────────────────────────────┐
│                      PHC / CLOUD                            │
│   Sync API ──► Application service ──► PostgreSQL           │
│                        │                                    │
│                        ▼                                    │
│              PHC Dashboard (React/Next.js)                  │
│                        │                                    │
│         Pediatrician: review / request info / follow-up     │
│                        │                                    │
│                        └────► pull queue ────► ASHA App     │
└─────────────────────────────────────────────────────────────┘
```

---

## 2. Safety Invariants (highest precedence in this document)

These are architectural constraints, not guidelines. Each has a test in Section 18.

**SI-1 — Deterministic decision.** The RED/YELLOW/GREEN band **MUST** be produced by the rule engine evaluating a structured `ClinicalAssessment` object. No generative model output may influence the band. The engine **MUST** be a pure function: `triage(assessment, ruleset) → TriageResult`, with no I/O, no clock reads, no randomness.

**SI-2 — Explainability.** Every result **MUST** carry a non-empty list of fired rule IDs with human-readable reasons in the worker's language. A band with no explanation **MUST** be treated as an engine error.

**SI-3 — No silent de-escalation from missing data.** If any rule capable of producing RED cannot be evaluated because an input is `UNKNOWN`, the engine **MUST** return `NEEDS_MORE_INFO` with the exact list of blocking questions. The UI **MUST NOT** display a band until those questions are answered or explicitly marked unobtainable. If marked unobtainable, the band **MUST** be floored at YELLOW (Section 10.7).

**SI-4 — Human escalation always available, de-escalation never.** The ASHA **MUST** be able to force-escalate a case to RED ("I am worried about this child") regardless of engine output. There **MUST NOT** be any UI path that lowers an engine-assigned band.

**SI-5 — Extraction never decides.** NLP output is a *draft*. The rule engine **MUST** consume only fields with `source ∈ {CONFIRMED_BY_WORKER, MEASURED, GUIDED_ANSWER}`. Fields still in `EXTRACTED_UNCONFIRMED` state **MUST** be treated as `UNKNOWN`.

**SI-6 — Out-of-scope routing.** Age < 2 months or ≥ 5 years, or pregnancy/adult patient selected, **MUST** short-circuit to `OUT_OF_SCOPE` with advice to contact the PHC. The engine **MUST NOT** attempt a band for these.

**SI-7 — Immutability of clinical records.** An `Assessment` **MUST** be append-only. Corrections create a new assessment linked via `supersedes_id`. Nothing in the sync path may overwrite clinical content (this replaces "last-write-wins" — see Section 12.5).

**SI-8 — Offline independence.** The path `audio → band → referral note → persisted` **MUST** complete with the device in airplane mode. Any code path that awaits network before showing a band is a defect.

**SI-9 — Traceability.** Every stored triage result **MUST** record `ruleset_version`, `engine_version`, `asr_model_version`, `extractor_version`, and `app_version`. A result whose ruleset version is unknown **MUST NOT** be displayed to a pediatrician without a warning banner.

**SI-10 — Positioning.** All user-facing surfaces **MUST** render the disclaimer: *"Clinical decision-support and triage aid. Not a diagnosis. Does not replace a doctor or emergency care."* The words "diagnosis", "prescribe", "treatment" **MUST NOT** appear as system claims in any UI string.

**SI-11 — Population data never decides.** No NFHS-5, HMIS, census, or other population-level value may appear in a triage rule condition or otherwise alter a band for an individual child. Enforced by a module-dependency test: `core-triage` **MUST NOT** be able to reference `district-profiles.json` (§22A).

---

## 3. Scope

> **Scope basis:** the official statement names WHO IMCI as the clinical guideline, and IMCI is defined for children 2 months–5 years. See §0.5 before defending this to a judge.

### 3.1 In scope (MVP)

- **Population:** children **2 months – 5 years** (60 months exclusive).
- **Clinical modules:** general danger signs, cough/difficult breathing, diarrhoea/dehydration, fever, plus nutrition screening via MUAC/oedema where measurable.
- **Languages:** Marathi (primary), Hindi, English. `TODO(decide)` confirm primary against ASR model availability (Section 8.2).
- **Inputs:** voice, manual symptom chips, guided yes/no questions, numeric vitals.
- **Outputs:** band + reasons + structured referral note + local persistence + sync.
- **PHC side:** prioritised queue, case detail, mark reviewed, request info, schedule follow-up, feedback capture.

### 3.2 Explicitly out of scope

Adult patients · maternal health · neonates (<2 months) · disease diagnosis · prescriptions/dosing · medical imaging · chatbot/free-form medical Q&A · all-India language coverage · automated model retraining · EHR/ABDM integration (post-hackathon) · analytics beyond simple counts.

Anything in this list **MUST NOT** be implemented. If a future round requires one, it becomes a spec change with a version bump of this document.

---

## 4. Component Inventory

| ID | Component | Runtime | Responsibility |
|---|---|---|---|
| C1 | `app-android` | Android 9+ | Field application; owns entire offline pipeline |
| C1.1 | `audio-capture` | Android | Mic capture, VAD, WAV/PCM buffering |
| C1.2 | `asr-engine` | Android (native/ONNX) | Offline speech → text |
| C1.3 | `extractor` | Kotlin (pure) | Text → draft clinical variables |
| C1.4 | `triage-core` | Kotlin (pure, JVM module) | Structured variables → band + reasons |
| C1.5 | `referral-gen` | Kotlin (pure) | Assessment → referral note (text + JSON) |
| C1.6 | `local-store` | Room + SQLCipher | Encrypted persistence, outbox |
| C1.7 | `sync-manager` | WorkManager | Push/pull, retry, idempotency |
| C2 | `backend-api` | JVM or Python | Sync endpoints, case service, auth, audit |
| C3 | `db-postgres` | PostgreSQL 15+ | System of record |
| C4 | `dashboard-web` | Next.js/React | Pediatrician + admin UI |
| C5 | `ruleset-content` | JSON files | Versioned IMCI-derived rules + lexicons |
| C6 | `eval-harness` | Kotlin/Python CLI | Golden-case regression + ASR WER benchmark |
| C7 | `popdata` | Python CLI (offline) | NFHS-5/HMIS ingestion → district profiles + analytics tables (§22A) |

**Critical design note:** `triage-core` (C1.4) **MUST** be a standalone pure-Kotlin/JVM module with **zero Android dependencies**, so it can be unit-tested on the JVM, reused server-side for verification, and audited independently.

---

## 5. Technology Stack

| Layer | Choice | Rationale |
|---|---|---|
| Mobile | Kotlin, Jetpack Compose, min SDK 28 (Android 9), target 34 | Team familiarity; Compose for fast UI iteration |
| DI | Hilt | Standard, minimal boilerplate |
| Concurrency | Coroutines + Flow | Structured concurrency for pipeline stages |
| Local DB | Room 2.6+ over SQLCipher (`net.zetetic:android-database-sqlcipher`) | Encrypted-at-rest with familiar ORM |
| Key storage | Android Keystore → passphrase for SQLCipher | Hardware-backed where available |
| Background work | WorkManager (constraint: `NetworkType.CONNECTED`) | Survives process death, OS-managed backoff |
| ASR | **AI4Bharat IndicConformer / IndicASR** via ONNX Runtime Mobile — **required by the problem statement (D2)** | Named dataset/model requirement; offline Indic support. A non-Indic engine MAY exist only as an internal fallback (§8.2), never as the primary or as the thing shown in the demo. |
| NLP | Deterministic lexicon + rules (no ML runtime) | Auditable, tiny, no model risk |
| Rule engine | Hand-written interpreter over JSON rule DSL | Zero dependencies, fully testable |
| Backend | **FastAPI (Python 3.11)** — `TODO(decide)` Spring Boot acceptable if team is stronger in JVM | Fastest path; Pydantic mirrors JSON contracts |
| DB | PostgreSQL 15 + `jsonb` for assessment payloads | Relational integrity + flexible clinical payload |
| Auth | JWT (access 15 min / refresh 30 d), Argon2id password hashing, role claims | Simple, offline-tolerant |
| Dashboard | Next.js 14 (App Router), TypeScript, TanStack Query, Tailwind | Fast build, good tables |
| Transport | HTTPS/TLS 1.2+ only; cleartext disabled in Android network config | Required by Section 16 |
| CI | GitHub Actions: unit tests + golden-case suite must pass to merge | Protects SI-1..SI-9 |

---

## 6. Android Application Architecture

### 6.1 Layering

```text
┌──────────────────────── UI (Compose) ───────────────────────┐
│ Screens + ViewModels. No clinical logic. No direct DB.      │
└───────────────────────────┬─────────────────────────────────┘
┌───────────────────── Domain (pure Kotlin) ──────────────────┐
│ UseCases · triage-core · extractor · referral-gen           │
│ No Android imports. 100% JVM-unit-testable.                 │
└───────────────────────────┬─────────────────────────────────┘
┌──────────────────────── Data ───────────────────────────────┐
│ Repositories · Room DAOs · Outbox · ASR adapter · Retrofit  │
└─────────────────────────────────────────────────────────────┘
```

**Rule:** dependencies point inward only. `triage-core` **MUST NOT** import anything from `data` or `ui`.

### 6.2 Gradle module structure

```text
/android
  /app                      → Application, DI wiring, navigation host
  /core-model               → Pure data classes (ClinicalAssessment, TriageResult…)
  /core-triage              → Rule engine interpreter + ruleset loader  (NO Android deps)
  /core-extraction          → Lexicon-based extractor                   (NO Android deps)
  /core-referral            → Referral note builder                     (NO Android deps)
  /feature-assessment       → Voice→confirm→vitals→result flow UI
  /feature-patients         → Patient list/create/history
  /feature-followup         → Follow-up inbox + reassessment entry
  /feature-sync-status      → Queue/status UI
  /data-local               → Room, SQLCipher, DAOs, outbox
  /data-remote              → Retrofit API, DTOs, auth interceptor
  /asr                      → ASR engine abstraction + ONNX impl + fake impl
  /shared-ui                → Design system, band chips, large-touch components
  /testing                  → Fakes, golden-case fixtures, test builders
```

### 6.3 Assessment flow state machine

`triage-core` and the UI coordinate through this explicit machine. Implement as a sealed class in `feature-assessment`.

```text
IDLE
 └─► PATIENT_SELECTED            (patient chosen or created; age known)
      └─► [age check] ──fail──► OUT_OF_SCOPE (terminal, SI-6)
      └─► CAPTURE_MODE_CHOICE    (voice | manual)
           ├─► RECORDING ─► TRANSCRIBING ─► EXTRACTED_DRAFT
           │                    └─(ASR fail/low conf)─► MANUAL_FALLBACK
           └─► MANUAL_FALLBACK ─────────────────────────┐
                                                        ▼
                                             CONFIRMATION            (SI-5)
                                                        │
                                                        ▼
                                             MANDATORY_QUESTIONS     (SI-3)
                                                        │
                                                        ▼
                                             VITALS_CAPTURE
                                                        │
                                                        ▼
                                             EVALUATING → NEEDS_MORE_INFO ─┐
                                                        │                  │
                                                        ▼                  │
                                             RESULT_SHOWN ◄────────────────┘
                                                        │
                                                        ▼
                                             REFERRAL_GENERATED
                                                        │
                                                        ▼
                                             PERSISTED_QUEUED  (terminal)
```

**Constraints:**
- Transition into `RESULT_SHOWN` is only legal from `EVALUATING` with a `TriageResult` of band ∈ {RED, YELLOW, GREEN}.
- `NEEDS_MORE_INFO` loops back to `MANDATORY_QUESTIONS` / `VITALS_CAPTURE` with the engine's `blocking_questions` list.
- `PERSISTED_QUEUED` **MUST** be reached before the UI allows navigating away; persistence happens *before* any network attempt (SI-8).
- The record **MUST** be written to the DB at `RESULT_SHOWN` as `status=DRAFT_COMPLETE` and flipped to `FINAL` at `PERSISTED_QUEUED`, so a crash never loses a completed assessment.

### 6.4 UI requirements (ASHA-facing)

- Voice-first: a single large mic button reachable one-handed; recording state visually obvious.
- Minimum touch target 56dp; minimum body text 18sp; high-contrast band colours plus **icon + text** (never colour alone — accounts for colour-blindness and poor screens).
- Every screen operable without typing except patient name and free-text notes.
- All strings localised via `strings.xml` (`values-mr`, `values-hi`, `values-en`). **MUST NOT** hardcode user-facing text.
- Band screen layout order: **band → reasons → what to do next → referral note → save**. Reasons are never behind a tap.
- Persistent footer disclaimer (SI-10).
- Offline indicator is always visible: `Offline · N pending` (never an error state — offline is normal).

---

## 7. Canonical Data Model

### 7.1 `ClinicalAssessment` (the contract everything revolves around)

This JSON is what the extractor fills, the UI confirms, the engine consumes, the referral generator renders, and the sync pushes. **Field names are frozen** — changing one is a breaking change requiring a version bump.

```jsonc
{
  "schema_version": "1.0.0",
  "assessment_id": "uuid-v4 (client-generated, idempotency key)",
  "patient_id": "uuid-v4",
  "worker_id": "uuid-v4",
  "device_id": "string",
  "created_at_device": "2026-08-21T10:14:03+05:30",
  "supersedes_id": "uuid-v4 | null",
  "encounter_type": "INITIAL | FOLLOW_UP",
  "followup_id": "uuid-v4 | null",
  "consent_obtained": true,

  "patient": {
    "age_months": 24,
    "sex": "M | F | OTHER | UNKNOWN",
    "village": "string | null",
    "weight_kg": 10.4,
    "caregiver_contact": "string | null"
  },

  "symptoms": {
    "fever": {"value": "YES|NO|UNKNOWN", "duration_days": 3, "source": "CONFIRMED_BY_WORKER"},
    "cough": {"value": "YES", "duration_days": 2, "source": "CONFIRMED_BY_WORKER"},
    "difficulty_breathing": {"value": "YES", "source": "GUIDED_ANSWER"},
    "diarrhoea": {"value": "NO", "duration_days": null, "source": "GUIDED_ANSWER"},
    "blood_in_stool": {"value": "UNKNOWN", "source": "UNSET"},
    "vomiting": {"value": "NO", "source": "GUIDED_ANSWER"}
  },

  "danger_signs": {
    "unable_to_drink_or_breastfeed": {"value": "NO", "source": "GUIDED_ANSWER"},
    "vomits_everything":            {"value": "NO", "source": "GUIDED_ANSWER"},
    "convulsions_this_illness":     {"value": "NO", "source": "GUIDED_ANSWER"},
    "convulsing_now":               {"value": "NO", "source": "GUIDED_ANSWER"},
    "lethargic_or_unconscious":     {"value": "NO", "source": "GUIDED_ANSWER"}
  },

  "observations": {
    "chest_indrawing":        {"value": "NO",      "source": "GUIDED_ANSWER"},
    "stridor_when_calm":      {"value": "NO",      "source": "GUIDED_ANSWER"},
    "grunting":               {"value": "UNKNOWN", "source": "UNSET"},
    "sunken_eyes":            {"value": "UNKNOWN", "source": "UNSET"},
    "skin_pinch":             {"value": "NORMAL | SLOW | VERY_SLOW | UNKNOWN", "source": "UNSET"},
    "drinking_pattern":       {"value": "NORMAL | EAGER_THIRSTY | POOR_OR_UNABLE | UNKNOWN"},
    "restless_irritable":     {"value": "NO", "source": "GUIDED_ANSWER"},
    "stiff_neck":             {"value": "UNKNOWN", "source": "UNSET"},
    "oedema_both_feet":       {"value": "NO", "source": "GUIDED_ANSWER"},
    "visible_severe_wasting": {"value": "NO", "source": "GUIDED_ANSWER"}
  },

  "vitals": {
    "temperature_c":     {"value": 38.7, "method": "AXILLARY", "source": "MEASURED"},
    "feels_hot_to_touch":{"value": "YES", "source": "GUIDED_ANSWER"},
    "respiratory_rate":  {"value": 58, "counted_seconds": 60, "source": "MEASURED"},
    "muac_mm":           {"value": null, "source": "NOT_AVAILABLE"}
  },

  "capture": {
    "input_mode": "VOICE | MANUAL | MIXED",
    "language": "mr-IN",
    "transcript_raw": "मुलाला तीन दिवसांपासून ताप आहे...",
    "transcript_confidence": 0.82,
    "audio_retained": false
  },

  "worker_override": {"escalate_to_red": false, "note": null},
  "worker_notes": "string | null",

  "versions": {
    "app": "0.4.1",
    "schema": "1.0.0",
    "ruleset": "imci-mvp-1.0.0",
    "engine": "1.0.0",
    "extractor": "1.0.0",
    "asr_model": "indicconformer-mr-v1"
  }
}
```

### 7.2 `source` enum semantics (enforces SI-5)

| Value | Meaning | Engine-visible? |
|---|---|---|
| `UNSET` | Never touched | No → `UNKNOWN` |
| `EXTRACTED_UNCONFIRMED` | NLP guessed it; worker hasn't confirmed | **No → `UNKNOWN`** |
| `CONFIRMED_BY_WORKER` | Worker accepted/edited the extracted value | Yes |
| `GUIDED_ANSWER` | Worker answered a direct yes/no question | Yes |
| `MEASURED` | Numeric value entered from a device/count | Yes |
| `NOT_AVAILABLE` | Worker declared it cannot be obtained (no thermometer/tape) | Yes, as `UNOBTAINABLE` → triggers Section 10.7 floor |

### 7.3 `TriageResult`

```jsonc
{
  "band": "RED | YELLOW | GREEN | NEEDS_MORE_INFO | OUT_OF_SCOPE",
  "determined_at": "2026-08-21T10:16:40+05:30",
  "fired_rules": [
    {
      "rule_id": "RESP-02",
      "severity": "RED",
      "category": "COUGH_BREATHING",
      "reason_key": "reason.fast_breathing",
      "reason_text": {"en": "Fast breathing for age (58/min, threshold 40/min)",
                      "mr": "वयानुसार जलद श्वास (५८/मिनिट, मर्यादा ४०/मिनिट)"},
      "evidence": {"respiratory_rate": 58, "age_months": 24, "threshold": 40}
    }
  ],
  "blocking_questions": [],
  "floored_by": null,
  "escalated_by_worker": false,
  "advice_key": "advice.red.urgent_referral",
  "ruleset_version": "imci-mvp-1.0.0",
  "engine_version": "1.0.0"
}
```

**`reason_text` MUST be generated from localised templates + evidence, not from a language model.**

### 7.4 Room schema (local)

```kotlin
@Entity(tableName = "patients")
data class PatientEntity(
  @PrimaryKey val id: String,          // uuid, client-generated
  val localCode: String,               // human-readable e.g. "P-1023", unique per device
  val name: String?,                   // MAY be blank; not required
  val dobOrAgeMonths: Int,
  val ageIsEstimated: Boolean,
  val sex: String,
  val village: String?,
  val caregiverContact: String?,
  val createdAt: Long,
  val updatedAt: Long,
  val serverId: String?,               // filled after first successful sync
  val syncState: String                // PENDING | SYNCED | CONFLICT
)

@Entity(tableName = "assessments")     // APPEND-ONLY (SI-7)
data class AssessmentEntity(
  @PrimaryKey val id: String,
  val patientId: String,
  val workerId: String,
  val encounterType: String,
  val followupId: String?,
  val supersedesId: String?,
  val payloadJson: String,             // full ClinicalAssessment (§7.1)
  val triageJson: String,              // full TriageResult (§7.3)
  val band: String,                    // denormalised for fast queries
  val referralText: String,
  val createdAtDevice: Long,
  val status: String,                  // DRAFT_COMPLETE | FINAL
  val rulesetVersion: String
)

@Entity(tableName = "outbox")
data class OutboxEntity(
  @PrimaryKey val id: String,          // == assessment/event id (idempotency key)
  val entityType: String,              // PATIENT | ASSESSMENT | FOLLOWUP_ACK
  val entityId: String,
  val payloadJson: String,
  val attemptCount: Int,
  val nextAttemptAt: Long,
  val lastError: String?,
  val state: String                    // PENDING | IN_FLIGHT | SENT | FAILED_PERMANENT
)

@Entity(tableName = "followups")       // pulled from server
data class FollowupEntity(
  @PrimaryKey val id: String,
  val patientId: String,
  val sourceAssessmentId: String,
  val priority: String,                // HIGH | NORMAL
  val instruction: String,
  val dueBy: Long,
  val status: String,                  // NEW | ACKNOWLEDGED | COMPLETED
  val completedByAssessmentId: String?
)

@Entity(tableName = "sync_state")
data class SyncStateEntity(
  @PrimaryKey val key: String,         // "pull_cursor", "last_success_at"
  val value: String
)
```

**Indices MUST exist on:** `assessments(patientId, createdAtDevice DESC)`, `assessments(band, status)`, `outbox(state, nextAttemptAt)`, `followups(status, dueBy)`.

**Migrations:** Room `fallbackToDestructiveMigration()` **MUST NOT** be used. Write explicit migrations from day one — a destructive migration on a health record store is data loss.

---

## 8. Voice & ASR Subsystem (C1.2)

### 8.1 Pipeline

```text
Mic (16 kHz mono PCM16)
  → VAD trim (silence head/tail)
  → Noise gate (simple RMS threshold; MUST NOT use heavy DSP)
  → Buffer (max 45 s; hard cut with warning)
  → ASR inference (ONNX Runtime Mobile, NNAPI/XNNPACK)
  → Transcript + mean token confidence
  → Language tag
  → Extractor (§9)
```

### 8.2 Engine abstraction

```kotlin
interface AsrEngine {
    val modelVersion: String
    val supportedLanguages: Set<String>
    suspend fun transcribe(pcm: ShortArray, sampleRate: Int, language: String): AsrResult
}

data class AsrResult(
    val text: String,
    val confidence: Float,           // 0f..1f, mean over tokens
    val languageDetected: String,
    val durationMs: Long,
    val engineError: AsrError? = null
)
```

Three implementations **MUST** exist:
1. `IndicConformerAsrEngine` — production ONNX.
2. `FakeAsrEngine` — returns fixtures; used by all instrumented tests and by demo-safe mode.
3. `NullAsrEngine` — always returns `engineError = UNAVAILABLE`; used to test the manual fallback path.

**Model selection is constrained, not open.** AI4Bharat IndicASR/IndicConformer is a named requirement (D2). The engineering task is therefore *making IndicASR fit the device*, not choosing between engines:

1. Export the target-language IndicConformer checkpoint to ONNX; quantise to int8 dynamic.
2. Benchmark on the reference device (§19) and record in `docs/asr-benchmark.md`: on-disk size, peak RAM, latency for a 12 s utterance, WER on ≥ 30 recorded clinical phrases per language.
3. If the budget is exceeded, reduce in this order: **quantise further → shrink beam width → cap utterance length → smaller IndicASR variant.**
4. Only if all four fail may a non-Indic engine (Vosk / whisper.cpp `base` int8) ship as an internal fallback behind the `AsrEngine` interface — and the deviation **MUST** be documented in `docs/asr-benchmark.md` with the failing numbers, because it is a departure from a stated requirement.

Verify the model licence permits redistribution inside the APK **before** Phase 4 (§24.2 item 1).

### 8.3 Confidence policy

| Condition | Behaviour |
|---|---|
| `confidence ≥ 0.75` | Show extracted draft normally |
| `0.50 ≤ confidence < 0.75` | Show draft with a "please check carefully" banner; pre-expand all fields |
| `confidence < 0.50` or empty text | **MUST** route to `MANUAL_FALLBACK`; do not show a draft at all |
| `engineError != null` | Route to `MANUAL_FALLBACK` with a neutral message ("Voice unavailable — tap to enter") |

Thresholds live in `RemoteConfig`/`BuildConfig`, not hardcoded in logic.

### 8.4 Code-mixing

Marathi–Hindi–English mixing is expected. The extractor (§9) — not the ASR — handles this: the lexicon carries synonyms across all three scripts/languages for every clinical concept, so a mixed transcript still maps correctly. **MUST NOT** attempt language-ID-based routing per word.

### 8.5 Audio retention

Default **MUST** be `audio_retained = false`: PCM buffer is discarded immediately after transcription. A per-deployment flag `RETAIN_AUDIO_FOR_QA` MAY keep audio in encrypted storage for model improvement, but only when explicit consent is recorded, and never syncs audio by default.

---

## 9. Symptom Extraction (C1.3)

### 9.1 Design stance

Deterministic, lexicon-driven, no ML runtime. It is a **draft-filler**, not a decision-maker (SI-5). Being wrong is acceptable and recoverable; being wrong *invisibly* is not, which is why the confirmation screen is mandatory.

### 9.2 Algorithm

```text
normalise(text)                     // lowercase, unicode NFC, strip punctuation,
                                    // devanagari digit → ascii digit
  → tokenise (whitespace + script-aware)
  → sliding n-gram match (n = 1..4) against lexicon entries
  → for each match:
       resolve negation window (§9.4)
       resolve duration (§9.5)
       emit ExtractedField(concept, value, span, source = EXTRACTED_UNCONFIRMED)
  → deduplicate by concept (longest span wins; explicit negation beats affirmation)
  → return ExtractionDraft
```

### 9.3 Lexicon format (`core-extraction/src/main/assets/lexicon.mr-hi-en.json`)

```jsonc
{
  "lexicon_version": "1.0.0",
  "concepts": [
    {
      "concept": "fever",
      "field_path": "symptoms.fever",
      "type": "BOOLEAN_WITH_DURATION",
      "phrases": {
        "mr": ["ताप", "ताप आहे", "अंग गरम", "कणकण"],
        "hi": ["बुखार", "ज्वर", "बदन गरम"],
        "en": ["fever", "temperature", "hot body", "running a temperature"]
      }
    },
    {
      "concept": "fast_breathing",
      "field_path": "symptoms.difficulty_breathing",
      "type": "BOOLEAN",
      "note_key": "note.fast_breathing_must_be_counted",
      "phrases": {
        "mr": ["श्वास वेगाने", "जलद श्वास", "धाप लागते", "दम लागतो"],
        "hi": ["तेज़ साँस", "साँस तेज़ चल रही", "साँस फूल रही"],
        "en": ["fast breathing", "breathing fast", "breathless", "panting"]
      }
    }
  ],
  "negations": {
    "mr": ["नाही", "नाहीये", "नको"],
    "hi": ["नहीं", "नही"],
    "en": ["no", "not", "without", "denies", "never"]
  },
  "duration_units": {
    "days":  {"mr": ["दिवस", "दिवसांपासून"], "hi": ["दिन"], "en": ["day", "days"]},
    "weeks": {"mr": ["आठवडा", "आठवडे"],      "hi": ["हफ्ता", "सप्ताह"], "en": ["week", "weeks"]},
    "hours": {"mr": ["तास"],                 "hi": ["घंटे"], "en": ["hour", "hours"]}
  },
  "number_words": {
    "mr": {"एक": 1, "दोन": 2, "तीन": 3, "चार": 4, "पाच": 5, "सहा": 6, "सात": 7},
    "hi": {"एक": 1, "दो": 2, "तीन": 3, "चार": 4, "पांच": 5, "छह": 6, "सात": 7},
    "en": {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7}
  }
}
```

The lexicon **MUST** cover every concept in §7.1 `symptoms` plus `vomiting`, `diarrhoea`, `blood_in_stool`, `convulsions`, `unable_to_drink`, `lethargy`. Observation-only fields (skin pinch, sunken eyes) are **guided-question-only** and **MUST NOT** be extracted from speech — they require the worker to look at the child.

### 9.4 Negation

Scope: a negation token negates concept matches within the **same clause** (delimited by `,` `।` `.` `और/आणि/and` or 6 tokens, whichever is shorter), in either direction (Indic languages are verb-final, so negation frequently follows the concept: *"जुलाब नाही"* = "no diarrhoea"). Bidirectional window is **MUST**, not optional.

### 9.5 Duration

Attach the nearest preceding numeric+unit pair within 5 tokens to the concept. Normalise to days (`hours → ceil(h/24)` minimum 1, `weeks → w*7`). Ambiguous → leave `duration_days = null` and add it to the confirmation screen as an explicit question.

### 9.6 Confirmation screen contract (mandatory step)

For every extracted field, render: **concept label · extracted value · source phrase highlighted in transcript · [✓ correct] [✗ wrong] [edit]**. Nothing advances to `MANDATORY_QUESTIONS` until each row is resolved. Confirmed rows flip `source` to `CONFIRMED_BY_WORKER`; rejected rows revert to `UNSET`.

### 9.7 Explicit non-goals

**MUST NOT** infer severity, **MUST NOT** infer unmentioned fields as "NO" (absence of mention ≠ absence of symptom — this is precisely what the mandatory question set exists for), **MUST NOT** call any network service.

---

## 10. Triage Rule Engine (C1.4) — the clinical core

### 10.1 Contract

```kotlin
object TriageEngine {
    const val VERSION = "1.0.0"
    fun evaluate(assessment: ClinicalAssessment, ruleset: Ruleset): TriageResult
}
```

Pure function. No coroutines, no clock, no I/O, no Android. Same inputs → byte-identical output, forever. This is what makes the system auditable.

### 10.2 Rule DSL

```jsonc
{
  "ruleset_id": "imci-mvp",
  "ruleset_version": "1.0.0",
  "source_note": "Derived from WHO IMCI chart booklet concepts for 2 months–5 years.",
  "clinical_signoff": {"reviewer": null, "date": null, "status": "PENDING"},
  "rules": [
    {
      "id": "DS-01",
      "category": "GENERAL_DANGER_SIGN",
      "severity": "RED",
      "requires": ["danger_signs.unable_to_drink_or_breastfeed"],
      "when": {"all": [
        {"field": "danger_signs.unable_to_drink_or_breastfeed", "op": "eq", "value": "YES"}
      ]},
      "reason_key": "reason.unable_to_drink",
      "advice_key": "advice.red.urgent_referral"
    }
  ]
}
```

**Operators (complete set — implement exactly these, no more):**
`eq` · `neq` · `gte` · `gt` · `lte` · `lt` · `in` · `known` · `unknown` · `count_true_at_least`

**Combinators:** `all` · `any` · `not`.

**Age-banded thresholds** use a `threshold_table`:

```jsonc
{
  "id": "RESP-02",
  "category": "COUGH_BREATHING",
  "severity": "RED",
  "requires": ["vitals.respiratory_rate", "patient.age_months"],
  "when": {"all": [
    {"field": "symptoms.cough", "op": "in", "value": ["YES"]},
    {"field": "vitals.respiratory_rate", "op": "gte", "threshold_table": {
        "key_field": "patient.age_months",
        "bands": [
          {"min": 2,  "max": 11, "value": 50},
          {"min": 12, "max": 59, "value": 40}
        ]
    }}
  ]},
  "reason_key": "reason.fast_breathing",
  "evidence_fields": ["vitals.respiratory_rate", "patient.age_months"]
}
```

### 10.3 Evaluation algorithm (implement exactly)

```text
1. SCOPE CHECK
   if age_months < 2 or age_months >= 60 → return OUT_OF_SCOPE
2. PROJECT INPUTS
   for each field: if source ∈ {UNSET, EXTRACTED_UNCONFIRMED} → value := UNKNOWN   (SI-5)
                   if source == NOT_AVAILABLE                 → value := UNOBTAINABLE
3. EVALUATE ALL RULES (no early exit — we need every reason)
   for each rule:
     if any field in rule.requires is UNKNOWN        → status = INDETERMINATE
     else if condition true                          → status = FIRED
     else                                            → status = NOT_FIRED
     (UNOBTAINABLE is not UNKNOWN: it evaluates as "cannot be true" but sets floor flag)
4. BLOCKING CHECK                                                        (SI-3)
   indeterminateRed := rules where status == INDETERMINATE and severity == RED
   if indeterminateRed is not empty
        and none of their required fields are UNOBTAINABLE
      → return NEEDS_MORE_INFO with blocking_questions = union(required fields)
5. BAND
   band := max severity among FIRED rules, ordered RED > YELLOW > GREEN
   if no rule fired → band := GREEN
6. FLOOR                                                                 (§10.7)
   if any RED-capable rule is INDETERMINATE due to UNOBTAINABLE input
      → band := max(band, YELLOW); floored_by := [field list]
7. WORKER OVERRIDE                                                       (SI-4)
   if worker_override.escalate_to_red → band := RED; escalated_by_worker := true
8. EXPLANATION
   fired_rules := FIRED rules sorted by severity desc, then category, then id
   if band != GREEN and fired_rules is empty → throw EngineInvariantViolation  (SI-2)
9. RETURN TriageResult
```

### 10.4 MVP ruleset content — `imci-mvp-1.0.0`

> `TODO(clinical)` — **Every threshold below MUST be verified line-by-line against the current official WHO IMCI chart booklet (and the state IMNCI adaptation) by a qualified clinician, and `clinical_signoff.status` set to `APPROVED`, before any demo or field use.** These are drafted from widely published IMCI classification concepts and are provided as an implementation skeleton, not as clinical authority. Do not present accuracy claims for an unreviewed ruleset.

**A. General danger signs → RED (any one)**

| ID | Condition |
|---|---|
| DS-01 | Unable to drink or breastfeed |
| DS-02 | Vomits everything |
| DS-03 | Convulsions during this illness |
| DS-04 | Convulsing now |
| DS-05 | Lethargic or unconscious |

**B. Cough / difficult breathing**

| ID | Condition | Band |
|---|---|---|
| RESP-01 | Chest indrawing | RED |
| RESP-02 | RR ≥ 50 (2–11 mo) or ≥ 40 (12–59 mo) | RED `TODO(clinical)` IMCI classifies isolated fast breathing as "pneumonia — treat at facility"; project policy biases to RED per §10.6. Confirm with reviewer. |
| RESP-03 | Stridor in a calm child | RED |
| RESP-04 | Grunting / nasal flaring / severe respiratory distress | RED |
| RESP-05 | Cough ≥ 14 days without fast breathing/indrawing | YELLOW |
| RESP-06 | Cough present, RR below threshold, no danger signs | GREEN + home-care advice |

**C. Diarrhoea / dehydration**

| ID | Condition | Band |
|---|---|---|
| DIA-01 | Severe dehydration: ≥2 of {lethargic/unconscious, sunken eyes, unable/poor drinking, skin pinch VERY_SLOW} | RED |
| DIA-02 | Some dehydration: ≥2 of {restless/irritable, sunken eyes, drinks eagerly/thirsty, skin pinch SLOW} | YELLOW |
| DIA-03 | Blood in stool | YELLOW (RED if any danger sign co-fires, which DS-* handles) |
| DIA-04 | Diarrhoea ≥ 14 days | YELLOW (RED if dehydration signs also fire) |
| DIA-05 | Diarrhoea, no dehydration signs, < 14 days | GREEN + ORS/zinc counselling advice `TODO(clinical)` wording |

**D. Fever**

| ID | Condition | Band |
|---|---|---|
| FEV-01 | Stiff neck | RED |
| FEV-02 | Temp ≥ 38.5 °C axillary in infant 2–3 months | RED `TODO(clinical)` confirm age cut and threshold |
| FEV-03 | Fever (≥ 37.5 °C axillary or feels hot) for ≥ 7 days | YELLOW |
| FEV-04 | Fever with any respiratory or dehydration YELLOW rule also firing | YELLOW |
| FEV-05 | Fever < 7 days, no danger signs, no other findings | GREEN + return-immediately advice |

**E. Nutrition (only when measurable)**

| ID | Condition | Band |
|---|---|---|
| NUT-01 | Oedema of both feet | RED |
| NUT-02 | MUAC < 115 mm | RED |
| NUT-03 | Visible severe wasting | RED |
| NUT-04 | MUAC 115–124 mm | YELLOW |

**F. Composite / caution**

| ID | Condition | Band |
|---|---|---|
| CMP-01 | ≥ 3 YELLOW-category rules fired | RED (multi-system caution) |
| CMP-02 | Worker escalation flag | RED (via step 7) |
| CMP-03 | Follow-up encounter where the previous band was RED and symptoms not improved | RED |

### 10.5 Mandatory question set

These fields are `requires` for at least one RED rule, so the UI **MUST** always collect them (they are the `MANDATORY_QUESTIONS` step), regardless of what the transcript said:

`unable_to_drink_or_breastfeed`, `vomits_everything`, `convulsions_this_illness`, `convulsing_now`, `lethargic_or_unconscious`, `chest_indrawing`, `stridor_when_calm`, plus, conditionally: if `cough=YES` → `respiratory_rate`; if `diarrhoea=YES` → `sunken_eyes`, `skin_pinch`, `drinking_pattern`.

They **MUST** be asked as short, concrete, observable yes/no prompts in the worker's language, one per screen, with an illustrative line of guidance (e.g. chest indrawing: *"When the child breathes IN, does the lower chest wall go IN?"*).

### 10.6 Asymmetric-cost policy

Under-triage (missing a sick child) is treated as far costlier than over-triage. Therefore: ties resolve upward; `UNOBTAINABLE` floors upward; thresholds sit at the conservative edge of their ranges. This policy **MUST** be stated in the pitch and in `docs/clinical-policy.md`, because it explains the expected false-positive rate rather than hiding it.

### 10.7 Unobtainable-input floor

If a worker has no thermometer, no MUAC tape, or cannot count RR, they mark the field `NOT_AVAILABLE`. The engine then cannot rule out the corresponding RED rules, so the band is floored at **YELLOW** with `floored_by: ["vitals.temperature_c"]` and the referral note states *"Temperature not measured — could not exclude fever criteria."* This is honest and safe: it never hides a gap, and never blocks the workflow.

### 10.8 Versioning

Rulesets ship as assets and MAY be updated over-the-air (signed, integrity-checked). The app **MUST** keep the last-known-good ruleset and roll back on parse failure. `assessments.rulesetVersion` **MUST** record the version actually used, so a case reviewed months later can be re-evaluated identically.

### 10.9 "On-device AI model" — how requirement R4 is satisfied

The statement asks for an **on-device AI model**. A judge or reviewer may read the deterministic rule engine as "not AI". This is the single most likely challenge to the design, so the answer must be prepared, honest, and technical.

**The system runs three AI components on-device, none of which call the cloud:**

| Layer | What it is | Why it is AI |
|---|---|---|
| **Speech recognition** | IndicConformer neural acoustic model, int8 ONNX, ~40–80 M params, running under ONNX Runtime Mobile with NNAPI | A deep neural network performing inference locally. This is the hardest ML engineering in the project. |
| **Language understanding** | Multilingual clinical concept extraction with negation scope resolution, duration normalisation, code-mix handling across three languages | NLP inference layer converting unstructured speech to structured clinical features |
| **Clinical inference** | Rule-based expert system over IMCI knowledge, with indeterminacy handling and asymmetric-cost escalation | Knowledge-based AI — the oldest and, for regulated clinical decisions, still the standard architecture |

**The defence to state out loud:**

> "The AI stack runs entirely on the phone: a neural speech model, a multilingual clinical NLP layer, and a knowledge-based clinical inference engine. We deliberately did not put a black-box neural network on the triage decision itself — not because we couldn't, but because a triage decision a health worker cannot see the reasoning for is a decision she won't trust, and one a doctor can't audit. Our engine tells you exactly which IMCI criterion fired and what value triggered it. That is a design choice about clinical safety, not a shortcut."

Then show the golden-case suite (§18.2) as the artefact that proves rigour. **MUST NOT** claim the rule engine is a trained model, and **MUST NOT** describe it as a "neural triage model" in any slide, README, or UI string. Honesty here is stronger than the claim.

### 10.10 Optional ML second-opinion model (escalate-only)

If the team wants a *trained* model in the loop without compromising SI-1, implement this — and only this shape. **This is a stretch feature: do not start before Phase 6 is complete.**

```text
ClinicalAssessment ──┬──► Rule engine (authoritative) ──► band
                     │
                     └──► ML risk model (advisory) ──► risk score 0..1
                                                          │
                          if score ≥ τ AND rule band ∈ {GREEN, YELLOW}
                                     └──► band := max(band, YELLOW)
                                          reason: "MODEL-01 elevated risk pattern"
```

**Constraints (all MUST):**
- The model may **only escalate**, never de-escalate. A high-confidence "low risk" score changes nothing.
- Its contribution appears as a distinct, labelled reason so the pediatrician can see which part of the output was model-driven.
- It is a separate, feature-flagged code path. `core-triage` stays pure; disabling the flag must produce byte-identical results to §10.3.
- Runs on-device (TFLite/ONNX, ≤ 5 MB). No cloud inference, ever.
- Training data: the golden-case set plus synthetic vignettes generated by perturbing IMCI criteria. It is **MUST NOT**-trainable on NFHS-5 or HMIS, which contain no per-patient triage labels (§22).
- The pitch phrasing is: *"a second-opinion safety net that can raise a flag but never lower one"* — never *"our AI diagnoses"*.

**Honest assessment:** this adds demo appeal and a real ML artefact, but a model trained on synthetic data has no clinical validity and **MUST** be described as a safety net rather than as evidence of accuracy. If time is short, skip it — §10.9 already satisfies R4.

---

## 11. Referral Note Generator (C1.5)

### 11.1 Contract

`fun build(assessment: ClinicalAssessment, result: TriageResult, locale: Locale): ReferralNote`
returning `{ plainText: String, structured: JsonObject }`. Deterministic template rendering — **MUST NOT** use a language model.

### 11.2 Two-tier structure (satisfies R8 — "act without back-and-forth")

A dense note is not an actionable note. A PHC doctor with a queue of patients needs the decision in the first five seconds, and the evidence available underneath when they want it. The note therefore has **two tiers rendered in one document**:

**Tier 1 — ACTION HEADER (≤ 8 lines, always visible, never collapsed).** This is what a doctor reads on a phone in a corridor. It must be sufficient to decide *see now / see today / routine* without opening anything.

```text
🔴 RED — SEE NOW
P-1023 · Male · 2 y 0 m · 10.4 kg · Kondhwa Khurd
FEVER 3d + COUGH 2d · Temp 38.7 · RR 58 (high for age)
WHY: Fast breathing 58/min ≥ 40/min threshold (12–59 mo)
DANGER SIGNS: none of 7 present
NOT CHECKED: MUAC (no tape)
ASHA Sunita D. (W-114) · 21-Aug 10:14 · reachable 9xxxxx1234
```

**Design rules for Tier 1 (all MUST):**
- Band word first, in plain imperative language (`SEE NOW` / `SEE TODAY` / `ROUTINE FOLLOW-UP`), not just a colour.
- Exactly one `WHY:` line — the single highest-severity fired rule with its numeric evidence. Additional reasons go to Tier 2.
- An explicit **negative** line: which danger signs were screened and found absent. Absence of a danger sign is clinical information, and stating it prevents the doctor phoning back to ask.
- An explicit **NOT CHECKED** line for every `UNOBTAINABLE`/`UNKNOWN` field. The most common cause of back-and-forth is the doctor not knowing whether a value is normal or simply unmeasured.
- The ASHA's name and a contact number, so if there *is* a question it takes one call, not a chain.

**Tier 2 — FULL RECORD** (everything below) supports the decision but is never required to make it.

### 11.2.1 Full template

```text
────────────────────────────────────────
REFERRAL / TRIAGE SUMMARY
Generated by ASHA Tele-Triage Companion
Decision support only — not a diagnosis
────────────────────────────────────────
🔴 RED — SEE NOW
P-1023 · Male · 2 y 0 m · 10.4 kg · Kondhwa Khurd
FEVER 3d + COUGH 2d · Temp 38.7 · RR 58 (high for age)
WHY: Fast breathing 58/min ≥ 40/min threshold (12–59 mo)
DANGER SIGNS: none of 7 present
NOT CHECKED: MUAC (no tape)
ASHA Sunita D. (W-114) · 21-Aug 10:14 · reachable 9xxxxx1234
────────────────────────────────────────
PATIENT:     P-1023            AGE: 2 y 0 m       SEX: M
VILLAGE:     Kondhwa Khurd     WEIGHT: 10.4 kg
ASSESSED BY: ASHA <name> (W-114)
DATE/TIME:   21-Aug-2026 10:14 IST
ENCOUNTER:   Initial

CHIEF COMPLAINTS
  • Fever — 3 days
  • Cough — 2 days
  • Fast breathing — reported and counted

VITALS
  Temperature ............ 38.7 °C (axillary)
  Respiratory rate ....... 58 / min (counted 60 s)
  MUAC ................... not measured

DANGER SIGNS SCREENED
  Unable to drink/breastfeed .......... No
  Vomits everything ................... No
  Convulsions this illness ............ No
  Convulsing now ...................... No
  Lethargic / unconscious ............. No
  Chest indrawing ..................... No
  Stridor when calm ................... No

TRIAGE:  🔴 RED — URGENT REFERRAL

WHY THIS BAND
  • [RESP-02] Fast breathing for age: 58/min ≥ threshold 40/min (12–59 months)

NOT ASSESSED / LIMITATIONS
  • MUAC tape unavailable — nutrition criteria not excluded

ADVICE GIVEN TO CAREGIVER
  • Take child to PHC immediately; do not delay overnight

WORKER NOTE
  Child appears tired; mother reports poor feeding since morning.

Ruleset imci-mvp-1.0.0 · Engine 1.0.0 · App 0.4.1
This summary is a triage aid for clinician review. It is not a diagnosis.
────────────────────────────────────────
```

### 11.3 Output channels

- On-screen (scrollable, copyable).
- Share as plain text (WhatsApp/SMS) — **MUST** warn that this leaves the encrypted app boundary, and **SHOULD** omit the caregiver contact number.
- Persisted with the assessment and synced as `structured` JSON (the dashboard renders its own view; it does not parse the plain text).
- **SMS-degraded mode (recommended, high demo value):** Tier 1 alone fits in ~300 characters. Where a village has 2G voice/SMS but no usable data, the app MAY send the ACTION HEADER by SMS to the PHC duty number immediately, with the full record following over normal sync later. This directly attacks the stated problem — *"poor rural internet makes cloud-dependent apps unusable"* — by showing the RED flag reaches a human even when data never does. Feature-flagged; **MUST NOT** include the child's name or caregiver number in the SMS.

### 11.4 Acceptance test for R8

Before Round 4, run this with someone playing the doctor role: show them **only Tier 1** for each of the four seed cases (§25.A) and ask them to state the disposition and name one question they would still need to phone the ASHA about. **The note fails R8 if a reasonable question remains** — fix the template, not the demo. Record the results in `docs/demo-script.md`.

---

## 12. Offline Storage & Synchronisation (C1.6, C1.7)

### 12.1 Principles

- The device is the **temporary system of record**; the server is the **durable** one.
- Writes are local-first and synchronous to disk before any UI transition (SI-8).
- Transport failure is **normal**, not exceptional — never surface it as an error dialog.

### 12.2 Outbox pattern

Every syncable mutation writes an `OutboxEntity` in the **same DB transaction** as the domain write. `SyncWorker` (WorkManager, `NetworkType.CONNECTED`) drains it.

```text
drain():
  batch := outbox where state = PENDING and nextAttemptAt <= now, limit 25, oldest first
  mark IN_FLIGHT
  POST /api/v1/sync/batch  { items: [...] }
  on 2xx  → per-item: SENT (and record serverId), delete after 7 days
  on 4xx  → FAILED_PERMANENT + surface in a "Needs attention" list (never silently drop)
  on 5xx / timeout / no network → PENDING with exponential backoff
```

**Backoff:** 30 s → 2 m → 10 m → 1 h → 6 h → 24 h (capped), with ±20 % jitter to prevent thundering-herd when a village regains signal and 40 devices sync at once.

### 12.3 Idempotency

`assessment_id` (client UUID v4) is the idempotency key. The server **MUST** treat a repeated `assessment_id` as a no-op returning the original resource (HTTP 200 with `"duplicate": true`), never a 409 and never a second row. This makes retry-after-timeout safe, which is the single most common rural failure mode.

### 12.4 Pull path

`GET /api/v1/sync/pull?cursor=<opaque>` returns follow-ups, info-requests, and review outcomes addressed to this worker, plus a new cursor. Cursor is server-generated (`updated_at`+`id` composite), never a client clock value.

### 12.5 Conflict resolution (replaces "last-write-wins")

**Clinical records are events, not mutable state.** Because assessments are append-only (SI-7), there is no clinical merge conflict to resolve — two assessments of the same child simply both exist, ordered by server receipt with device timestamp preserved.

| Entity | Strategy |
|---|---|
| `assessments` | Append-only. No update path exists. Corrections use `supersedes_id`; both rows are retained and the dashboard shows the chain. |
| `patients` (demographics) | Field-level last-write-wins **by server receipt order**, not device clock (device clocks in the field are unreliable). Conflicting values are logged to `patient_conflicts` for admin review, never silently dropped. |
| Duplicate patient identity | Server runs a fuzzy match on `(name, age_months ±2, village, caregiver_contact)`; suspected duplicates are flagged for PHC-admin merge — **MUST NOT** auto-merge patient records. |
| `followups` | Server-owned. Device may only append an acknowledgement or a completing assessment. |

**Clock skew:** both `created_at_device` and server `received_at` are stored. All ordering, cursors, and dashboard sort **MUST** use `received_at`. If `|device − server| > 10 min`, the record is tagged `clock_skew=true` and the dashboard shows a small caution icon.

### 12.6 Sync status UX

Persistent chip: `Offline · 3 pending` / `Syncing 2 of 3…` / `All synced ✓ 10:42`. Tapping opens a list with per-item state, last error (plain language), and a manual **Retry now**. No blocking spinners anywhere in the assessment flow.

---

## 13. Backend (C2) and Database (C3)

### 13.1 Service layout (FastAPI)

```text
/backend
  /app
    main.py                 → app factory, middleware, CORS, request-id
    /api/v1
      auth.py               → login, refresh, logout
      sync.py               → batch push, pull
      cases.py              → queue, detail, review, info-request
      followups.py          → create, list, complete
      patients.py           → list, detail, merge (admin)
      admin.py              → workers, devices, rulesets
      health.py             → liveness/readiness
    /domain
      triage_verifier.py    → re-runs the ruleset server-side (§13.5)
      referral_view.py      → structured → dashboard view model
    /repo                   → SQLAlchemy repositories
    /models                 → Pydantic DTOs mirroring §7 exactly
    /security               → JWT, Argon2id, RBAC dependency
    /audit                  → append-only audit writer
  /migrations               → Alembic
  /tests
```

### 13.2 Authentication & authorisation

- `POST /auth/login` → `{access_token (15 min), refresh_token (30 d), role, worker_id}`.
- Roles: `ASHA`, `PEDIATRICIAN`, `PHC_ADMIN`. Enforced by a FastAPI dependency on every route; **MUST NOT** rely on the client hiding UI.
- Device binding: refresh tokens are bound to `device_id`; admin can revoke a lost device, invalidating its refresh tokens.
- Long offline periods are expected → the app **MUST** keep working fully offline with an expired access token, and re-authenticate only at sync time (refresh, or prompt for PIN).
- Rate limits: 5 login attempts / 15 min / account; 60 sync requests / min / device.

### 13.3 API contract (v1)

All requests: `Authorization: Bearer <jwt>`, `X-Request-Id`, `X-App-Version`. All errors use RFC-7807 `application/problem+json`.

```http
POST /api/v1/sync/batch
{
  "device_id": "dev-9f2",
  "items": [
    {"type": "PATIENT",    "id": "uuid", "payload": { ... }},
    {"type": "ASSESSMENT", "id": "uuid", "payload": { ClinicalAssessment §7.1 },
     "triage": { TriageResult §7.3 }, "referral_text": "..." },
    {"type": "FOLLOWUP_ACK", "id": "uuid", "followup_id": "uuid"}
  ]
}
→ 200
{
  "results": [
    {"id": "uuid", "status": "ACCEPTED", "server_id": "…", "duplicate": false},
    {"id": "uuid", "status": "REJECTED", "error": {"code": "SCHEMA_VERSION_UNSUPPORTED",
                                                   "detail": "…", "retryable": false}}
  ],
  "server_time": "2026-08-21T10:44:02Z"
}
```

```http
GET  /api/v1/sync/pull?cursor=<opaque>&limit=100
→ { "followups": [...], "info_requests": [...], "reviews": [...], "next_cursor": "..." }

GET  /api/v1/cases?band=RED&status=NEW&phc_id=…&page=1&page_size=25&sort=received_at:desc
→ { "items": [ { case summary } ], "total": 42 }

GET  /api/v1/cases/{assessment_id}
→ { patient, assessment, triage, referral, worker, history[], flags{clock_skew, ruleset_unknown} }

POST /api/v1/cases/{assessment_id}/review
{ "outcome": "REVIEWED | NEEDS_MORE_INFO | ESCALATED",
  "agreement": "AGREE | SHOULD_BE_HIGHER | SHOULD_BE_LOWER",   // §15.3 feedback
  "clinician_band": "RED|YELLOW|GREEN|null",
  "notes": "string" }
→ 201 { review_id }

POST /api/v1/cases/{assessment_id}/info-request
{ "questions": ["Re-count respiratory rate", "Check for chest indrawing"] } → 201

POST /api/v1/cases/{assessment_id}/followup
{ "priority": "HIGH", "instruction": "Reassess respiratory rate and temperature",
  "due_by": "2026-08-22T10:00:00Z" } → 201 { followup_id }

GET  /api/v1/health → { "status": "ok", "db": "ok", "version": "…" }
```

**Payload limits:** 2 MB per batch, 25 items. Reject oversize with 413 + `retryable: false`.

### 13.4 PostgreSQL schema

```sql
CREATE TABLE workers (
  id UUID PRIMARY KEY,
  code TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('ASHA','PEDIATRICIAN','PHC_ADMIN')),
  phc_id UUID NOT NULL REFERENCES phcs(id),
  password_hash TEXT NOT NULL,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE phcs (
  id UUID PRIMARY KEY, name TEXT NOT NULL, district TEXT, block TEXT
);

CREATE TABLE devices (
  id TEXT PRIMARY KEY, worker_id UUID REFERENCES workers(id),
  last_seen_at TIMESTAMPTZ, app_version TEXT, revoked BOOLEAN DEFAULT FALSE
);

CREATE TABLE patients (
  id UUID PRIMARY KEY,
  phc_id UUID NOT NULL REFERENCES phcs(id),
  local_code TEXT,
  name TEXT,
  age_months INT NOT NULL CHECK (age_months >= 0),
  age_is_estimated BOOLEAN DEFAULT TRUE,
  sex TEXT,
  village TEXT,
  caregiver_contact TEXT,
  created_by UUID REFERENCES workers(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  possible_duplicate_of UUID REFERENCES patients(id)
);

-- APPEND-ONLY. No UPDATE grant for the app role on clinical columns.
CREATE TABLE assessments (
  id UUID PRIMARY KEY,                      -- client-generated idempotency key
  patient_id UUID NOT NULL REFERENCES patients(id),
  worker_id  UUID NOT NULL REFERENCES workers(id),
  device_id  TEXT REFERENCES devices(id),
  encounter_type TEXT NOT NULL CHECK (encounter_type IN ('INITIAL','FOLLOW_UP')),
  followup_id UUID REFERENCES followups(id),
  supersedes_id UUID REFERENCES assessments(id),
  payload      JSONB NOT NULL,              -- ClinicalAssessment §7.1
  triage       JSONB NOT NULL,              -- TriageResult §7.3
  band TEXT NOT NULL CHECK (band IN ('RED','YELLOW','GREEN','OUT_OF_SCOPE')),
  referral_text TEXT NOT NULL,
  ruleset_version TEXT NOT NULL,
  engine_version  TEXT NOT NULL,
  app_version     TEXT,
  created_at_device TIMESTAMPTZ NOT NULL,
  received_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  clock_skew BOOLEAN NOT NULL DEFAULT FALSE,
  status TEXT NOT NULL DEFAULT 'NEW'
         CHECK (status IN ('NEW','REVIEWED','INFO_REQUESTED','FOLLOWUP_SCHEDULED','CLOSED'))
);
CREATE INDEX idx_assess_queue   ON assessments (band, status, received_at DESC);
CREATE INDEX idx_assess_patient ON assessments (patient_id, received_at DESC);
CREATE INDEX idx_assess_payload ON assessments USING GIN (payload);

CREATE TABLE reviews (
  id UUID PRIMARY KEY,
  assessment_id UUID NOT NULL REFERENCES assessments(id),
  reviewer_id UUID NOT NULL REFERENCES workers(id),
  outcome TEXT NOT NULL,
  agreement TEXT,                            -- AGREE | SHOULD_BE_HIGHER | SHOULD_BE_LOWER
  clinician_band TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE followups (
  id UUID PRIMARY KEY,
  patient_id UUID NOT NULL REFERENCES patients(id),
  source_assessment_id UUID NOT NULL REFERENCES assessments(id),
  assigned_worker_id UUID REFERENCES workers(id),
  priority TEXT NOT NULL CHECK (priority IN ('HIGH','NORMAL')),
  instruction TEXT NOT NULL,
  due_by TIMESTAMPTZ,
  status TEXT NOT NULL DEFAULT 'NEW'
         CHECK (status IN ('NEW','ACKNOWLEDGED','COMPLETED','CANCELLED')),
  completed_by_assessment_id UUID REFERENCES assessments(id),
  created_by UUID REFERENCES workers(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE info_requests (
  id UUID PRIMARY KEY,
  assessment_id UUID NOT NULL REFERENCES assessments(id),
  questions JSONB NOT NULL,
  status TEXT NOT NULL DEFAULT 'OPEN',
  created_by UUID REFERENCES workers(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE rulesets (
  version TEXT PRIMARY KEY,
  content JSONB NOT NULL,
  signoff_reviewer TEXT, signoff_date DATE,
  status TEXT NOT NULL CHECK (status IN ('DRAFT','APPROVED','RETIRED')),
  published_at TIMESTAMPTZ
);

CREATE TABLE sync_log (
  id BIGSERIAL PRIMARY KEY, device_id TEXT, worker_id UUID,
  item_count INT, accepted INT, rejected INT, duplicates INT,
  request_id TEXT, created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE audit_log (                        -- append-only, no DELETE grant
  id BIGSERIAL PRIMARY KEY,
  actor_id UUID, actor_role TEXT, action TEXT NOT NULL,
  entity_type TEXT, entity_id TEXT,
  request_id TEXT, ip INET,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE patient_conflicts (
  id BIGSERIAL PRIMARY KEY, patient_id UUID REFERENCES patients(id),
  field TEXT, existing_value TEXT, incoming_value TEXT,
  device_id TEXT, created_at TIMESTAMPTZ DEFAULT now(), resolved BOOLEAN DEFAULT FALSE
);
```

**Grants:** the application DB role **MUST NOT** hold `UPDATE`/`DELETE` on `assessments` or `audit_log`. Enforce SI-7 at the database, not just in code.

### 13.5 Server-side triage verification (recommended, high pitch value)

On ingest, the server re-runs the same ruleset version against the received payload and compares to the device's band.
- Match → store `verified = true`.
- Mismatch → store `verified = false`, flag the case, alert admin. A mismatch means tampering, a version skew, or an engine bug — all things you want to know.

Implementation: either a small Python port of the interpreter (§10.3) with a shared JSON conformance test suite, or run `core-triage` on the JVM as a sidecar. **The shared golden-case fixture set (§18.2) MUST pass identically on both implementations.**

---

## 14. PHC Dashboard (C4)

### 14.1 Routes

```text
/login
/queue                     → prioritised case list (default landing)
/cases/[assessmentId]      → case detail + actions
/patients/[patientId]      → longitudinal timeline of assessments
/followups                 → scheduled follow-ups + overdue
/analytics                 → NFHS-5/HMIS population panels (§22A.1 Use 3)
/admin/workers             → CRUD, device revoke        (PHC_ADMIN)
/admin/rulesets            → view versions, publish      (PHC_ADMIN)
/admin/duplicates          → patient merge review        (PHC_ADMIN)
```

### 14.2 Queue

- Default sort: **RED first, then oldest `received_at` first** (an old RED must not be buried by a new one).
- Row: band chip · patient code · age · village · top 2 reasons · time since receipt · ASHA name · status.
- Visual ageing: RED unreviewed > 2 h gets a pulsing "overdue" marker.
- Filters: band, status, village, worker, date range. Free-text search on patient code.
- Empty state: "No cases awaiting review" — not an error.

### 14.3 Case detail

Sections in fixed order: **band + reasons → vitals → symptoms → danger-sign screen (all answers, including the negatives — absence of danger signs is clinically meaningful) → limitations/not-assessed → worker note → referral text → patient history → actions.**

Flags rendered as caution banners when present: `clock_skew`, `ruleset_unknown`, `verified=false`, `escalated_by_worker`, `floored_by`.

Actions: **Mark reviewed · Request more info · Schedule follow-up · Escalate**. Each opens a small form and posts per §13.3.

### 14.4 Non-functional

- Works on 1024×768 (PHC desktops are old) and on a phone browser.
- Optimistic UI with rollback on failure; no destructive action without confirm.
- No patient data in URLs beyond opaque UUIDs; no analytics/third-party scripts on any page rendering patient data.

---

## 15. Follow-Up Loop

### 15.1 Flow

```text
Pediatrician → POST /cases/{id}/followup
   → row in followups (status NEW)
   → ASHA app pulls at next sync
   → local notification: "Follow-up required: P-1023 · HIGH · due in 24 h"
   → ASHA opens follow-up → starts assessment with encounter_type = FOLLOW_UP,
     prefilled patient, previous band shown read-only for context
   → new assessment links followup_id; on sync, server sets
     followups.status = COMPLETED, completed_by_assessment_id = <new id>
   → pediatrician sees both assessments side by side on the patient timeline
```

### 15.2 Overdue handling

If `due_by` passes with status ∈ {NEW, ACKNOWLEDGED}, the dashboard shows it as overdue and the ASHA app pins it to the top of the home screen. No automated escalation to anyone else — a human decides.

### 15.3 Clinician feedback (validation data, NOT auto-training)

Each review records `agreement` and optional `clinician_band`. This produces an auditable dataset of agreement/disagreement per rule.

**MUST NOT** implement automatic retraining or automatic rule mutation. The correct claim is: *"Pediatrician feedback is collected as supervised validation data for future, human-reviewed rule refinement."* Any rule change goes through `TODO(clinical)` sign-off and a ruleset version bump.

Derived metric worth showing in the final pitch: **agreement rate by band**, and **under-triage count** (clinician_band higher than engine band) — which is the number that actually matters clinically.

---

## 16. Security & Privacy

| Control | Requirement |
|---|---|
| Encryption at rest | SQLCipher (AES-256). Key generated on first run, wrapped by Android Keystore. **MUST NOT** hardcode or ship a key. |
| Screen lock | App requires worker PIN/biometric on cold start and after 5 min background. Works fully offline. |
| Encryption in transit | TLS 1.2+ only. `cleartextTrafficPermitted=false`. Certificate pinning **SHOULD** be enabled for production. |
| Auth | Argon2id password hashing; short-lived access tokens; device-bound refresh tokens; admin revoke. |
| Data minimisation | Child name optional. Caregiver phone optional and excluded from external shares. Audio not retained by default. |
| Consent | `consent_obtained` boolean captured at patient creation with a scripted verbal-consent line shown in the local language. |
| Retention | Local: purge synced assessments older than 90 days from the device (server retains). Configurable per deployment. |
| Access control | Pediatricians see only their PHC's cases. Enforced in the repository layer with `phc_id` scoping, not in the UI. |
| Audit | Every case read and every clinical action writes `audit_log`. Append-only. |
| Screenshots | `FLAG_SECURE` on all screens showing patient data. |
| Logging | **MUST NOT** log transcripts, names, contacts, or full payloads. Log IDs and counts only. Enforce with a lint rule / CI grep on `Log.` calls. |
| Backups | `android:allowBackup="false"` — no clinical data into cloud backups. |
| Secrets | No credentials in the repo. `.env` + CI secrets. A committed secret is a build-breaking failure. |

---

## 17. Observability

- **Device:** structured local log ring buffer (7 days, redacted), exportable by an admin for debugging. Counters: assessments completed, ASR failures, fallback-to-manual rate, median ASR latency, sync success rate, outbox depth.
- **Server:** request-id propagation, `sync_log` metrics, `/health`, error rate by endpoint, ingest lag (`received_at − created_at_device`) histogram, band distribution over time.
- **Product metrics worth showing judges:** median time from voice-start to band; % assessments completed fully offline; sync success rate on first attempt; RED cases reviewed within 2 h; fallback-to-manual rate; clinician agreement rate.

**MUST NOT** send any third-party analytics SDK events containing clinical content.

---

## 18. Testing & Validation

### 18.1 Test pyramid

| Layer | Coverage requirement |
|---|---|
| `core-triage` unit | **100 % branch coverage on rule evaluation.** Non-negotiable. |
| `core-extraction` unit | ≥ 40 transcripts per language incl. negation, code-mix, numerals |
| Repository/DAO | Room in-memory: outbox transactionality, crash-mid-flow persistence |
| Sync integration | MockWebServer: timeout, 500, 409-duplicate, partial batch rejection, token expiry |
| UI (Compose) | State machine legality: cannot reach `RESULT_SHOWN` without a `TriageResult` |
| Backend | pytest per endpoint + RBAC matrix (every role × every route) |
| E2E | Airplane-mode scripted scenario (§21 R4) run before every demo |

### 18.2 Golden clinical case set (the most important artefact in the repo)

`/docs/clinical/golden-cases.json` — **minimum 60 synthetic vignettes**, each with inputs and the expected band + expected fired rule IDs.

```jsonc
{
  "case_id": "GC-014",
  "description": "24-month-old, cough 2 days, RR 58, no danger signs, temp 38.7",
  "input": { ClinicalAssessment §7.1 },
  "expect": { "band": "RED", "must_include_rules": ["RESP-02"],
              "must_not_include_rules": ["DS-01"] },
  "clinical_review": {"reviewer": null, "status": "PENDING"}
}
```

Required coverage: every rule ID fires in ≥ 1 case · every rule stays silent in ≥ 1 near-miss case (one unit below threshold) · age-band boundaries (2, 11, 12, 59 months) · every `NEEDS_MORE_INFO` blocking path · every `UNOBTAINABLE` floor path · worker override · out-of-scope ages · follow-up escalation (CMP-03).

CI **MUST** fail if any golden case regresses. A ruleset version bump **MUST** be accompanied by a golden-case diff report.

### 18.3 What MUST NOT be claimed

Without a clinician-reviewed ruleset and a real evaluation, the project **MUST NOT** state sensitivity/specificity/accuracy figures, imply validation on real patients, or use NFHS-5/HMIS as evidence of triage accuracy (they are population/facility-level datasets — see §22). Permitted claims: *"passes N clinician-reviewed test vignettes covering M IMCI-derived rules"* and *"conservative by design; expected to over-refer."*

### 18.4 ASR benchmark

Record ≥ 30 realistic clinical utterances per language (varied speakers, background noise, code-mixing). Report WER and end-to-end latency in `docs/asr-benchmark.md`. Re-run when the model changes. This is also honest demo-risk data: if WER is high in noise, the manual fallback becomes the headline feature rather than a hidden failure.

---

## 19. Performance Budgets (reference device)

**Reference device (buy or emulate one early):** ~₹8–10k Android phone — Snapdragon 680-class or lower, 3–4 GB RAM, Android 11–13, 32 GB storage. All budgets are measured here, never on a flagship.

| Metric | Budget | Hard fail |
|---|---|---|
| App cold start → home | ≤ 2.5 s | > 5 s |
| ASR model load (first use, warm-kept afterwards) | ≤ 3 s | > 8 s |
| ASR: 12 s utterance → transcript | ≤ 6 s | > 12 s |
| Extraction | ≤ 150 ms | > 500 ms |
| **Triage evaluation** | **≤ 50 ms** | > 200 ms |
| Referral generation | ≤ 100 ms | > 300 ms |
| Save + queue | ≤ 200 ms | > 1 s |
| **Voice-start → band displayed (excl. human confirm)** | **≤ 15 s** | > 25 s |
| APK size | ≤ 180 MB incl. model | > 250 MB |
| Peak RAM during ASR | ≤ 700 MB | OOM |
| Battery: 20 assessments | ≤ 12 % | > 25 % |

Mitigations if exceeded: quantise to int8, prefer a smaller model, lazy-load ASR only on first voice use, keep the model warm in a bound service during a session, and offer a "low-power mode" that defaults to manual entry.

---

## 20. Repository Layout

```text
/
├── README.md
├── architecture.md                  ← this file (source of truth)
├── /docs
│   ├── clinical-policy.md           ← asymmetric-cost policy, positioning, disclaimers
│   ├── asr-benchmark.md
│   ├── demo-script.md
│   ├── threat-model.md
│   └── /clinical
│       ├── golden-cases.json
│       └── signoff.md               ← clinician review record
├── /rules
│   ├── imci-mvp-1.0.0.json
│   └── CHANGELOG.md
├── /lexicon
│   └── lexicon.mr-hi-en.json
├── /android                         ← §6.2 modules
├── /backend                         ← §13.1
├── /dashboard                       ← Next.js
├── /tools
│   ├── eval-harness/                ← runs golden cases on both engines
│   ├── popdata/                     ← NFHS-5 + HMIS ingestion (§22A.2)
│   └── seed/                        ← demo seed data
└── /.github/workflows
    ├── android.yml                  ← build + unit + golden cases
    ├── backend.yml                  ← pytest + alembic check
    └── dashboard.yml
```

---

## 21. Build Order & Round Milestones

Build in dependency order. **Do not start with the ASR model** — it is the highest-risk, lowest-differentiation component and it blocks nothing if you use `FakeAsrEngine` for weeks.

### Phase 0 — Skeleton (pre-Round 2)
Repo, modules, CI, `core-model` data classes, disclaimer strings. **DoD:** CI green on an empty test suite.

### Phase 1 — Clinical core (highest value, build first)
`core-triage` interpreter + `imci-mvp-1.0.0` draft + 60 golden cases + 100 % branch coverage.
**DoD:** `./gradlew :core-triage:test` passes all golden cases; engine has zero Android imports.

### Phase 2 — Local persistence
Room + SQLCipher, append-only assessments, outbox, migrations.
**DoD:** kill-the-app-mid-flow test proves no completed assessment is lost.

### Phase 3 — Assessment UI + manual path
Full state machine (§6.3) using **manual entry only**. Confirmation screen, mandatory questions, RR tap-counter, band screen with reasons, referral note.
**DoD:** a complete RED case can be produced end-to-end in airplane mode with no ASR at all. *(This alone is a demoable product.)*

### Phase 4 — Voice
`AsrEngine` abstraction, `FakeAsrEngine` first, then ONNX impl; extractor + lexicon; confidence routing; fallback.
**DoD:** benchmark recorded; fallback path proven by `NullAsrEngine` test.

### Phase 5 — Backend + sync
Auth, `/sync/batch` with idempotency, Postgres schema, outbox drain, backoff.
**DoD:** kill the server mid-sync; no duplicates, no loss, queue drains on recovery.

### Phase 6 — Dashboard
Queue, case detail, mark reviewed.
**DoD:** RED case created offline appears at the top of the queue within 10 s of reconnect.

### Phase 6.5 — Population data subsystem
`tools/popdata` ingestion, bundled district profiles, adaptive prompt boosts, `/analytics` page.
**DoD:** every number on the analytics page traces to a government source URL and a retrieval date; no NFHS-5/HMIS value reaches `core-triage` (assert with a module-dependency test).

### Phase 7 — Follow-up loop
Follow-up create/pull/complete, info requests, patient timeline, feedback capture.
**DoD:** full circle demoed: assessment → review → follow-up → reassessment → both visible on timeline.

### Phase 8 — Hardening & demo
Localisation pass, accessibility, seed data, demo script, offline rehearsal, failure drills.

### Mapping to competition rounds

| Round | Phases | Demo claim |
|---|---|---|
| R1 (pitch) | 0–1 (+ mockups) | Vision, architecture, safety model, roadmap. Show the rule engine and golden cases as proof of rigour — it differentiates you from slide-only teams. |
| R2 | 2–4 + minimal 5–6 | *"Offline voice → explainable triage → referral → case visible to a pediatrician."* |
| R3 | 5–6.5 complete (7 if time) | *"The case survives intermittent connectivity, and NFHS-5/HMIS data shows the coverage gap we are closing."* |
| R4 | 8 | One continuous scripted story, live, in airplane mode. |

---

## 22. Data Sources — Correct Usage

| Source | Correct use | Forbidden use |
|---|---|---|
| **WHO IMCI** | Sole clinical basis for `imci-mvp-*.json` rules; cite chart-booklet sections per rule | Copying protected material verbatim into the app UI without attribution |
| **NFHS-5** | Problem framing: child mortality, ARI/diarrhoea prevalence, care-seeking gaps; district selection for the pitch | **MUST NOT** be used as patient-level training data or as evidence of triage accuracy |
| **HMIS** | PHC workload context, facility burden, regional trend slides | Same prohibition as above |
| **AI4Bharat IndicVoices/IndicASR** | ASR model + WER benchmarking; verify licence permits offline redistribution before shipping in the APK | Claiming clinical validation from a speech dataset |

Each rule in the ruleset **SHOULD** carry a `source_ref` string naming the guideline section it derives from — this is what makes the ruleset defensible to a clinical judge.

---

## 22A. Population Data Subsystem — NFHS-5 + HMIS (requirements D3, D4)

NFHS-5 and HMIS are **named requirements**, so "we mentioned them on a slide" is a weak answer. They are also, correctly, useless as clinical training data — neither contains per-child triage labels. The resolution: give them a real subsystem where population data belongs — **context, targeting, and impact measurement — never the individual triage decision.**

**Hard boundary (MUST):** no NFHS-5 or HMIS value may ever appear in a `when` clause of a triage rule, or otherwise alter a band. Population priors change *what the app asks* and *what the dashboard shows*. They never change *what the engine decides* for a specific child. Violating this makes the system discriminate by postcode, which is both unsafe and indefensible.

### 22A.1 Three legitimate uses

**Use 1 — Adaptive screening prompts (on-device, pre-decision).**
District-level prevalence drives *which optional questions are surfaced*, improving data completeness without touching the rules. Example: in a district where NFHS-5 shows high child wasting, the app promotes MUAC measurement from optional to prominently prompted; where diarrhoea prevalence in under-fives is high, the diarrhoea question block is expanded by default.

```jsonc
// /data/district-profiles.json — bundled, ~1 KB per district
{
  "district_code": "MH-PUNE",
  "source": "NFHS-5 2019-21, district factsheet",
  "indicators": {
    "under5_wasting_pct": 21.4,
    "under5_ari_2wk_pct": 2.6,
    "under5_diarrhoea_2wk_pct": 7.1,
    "care_seeking_ari_pct": 68.0,
    "full_immunisation_pct": 76.3,
    "institutional_births_pct": 94.1
  },
  "prompt_boosts": ["muac", "diarrhoea_block"]
}
```

The rule engine **MUST NOT** receive this object. It is consumed only by the questionnaire builder in `feature-assessment`. Every boosted prompt is logged so the effect is auditable.

**Use 2 — PHC dashboard population context (post-decision).**
The case detail page shows a small, clearly separated panel: *"District context (NFHS-5): under-5 wasting 21.4 %, ARI care-seeking 68 %."* Labelled **context, not evidence**, and rendered visually distinct from the triage reasons so it can never be mistaken for one.

**Use 3 — Impact and coverage analytics (the strongest use, ties to R10).**
HMIS gives the denominator the problem statement is built on. The dashboard's `/analytics` page answers questions a PHC actually has:

| Panel | Computation | Source |
|---|---|---|
| Coverage ratio | assessments this month ÷ estimated under-5 population in the catchment | HMIS + census |
| Expected vs observed caseload | observed RED+YELLOW referrals vs HMIS-reported PHC child OPD/referral volume for the block | HMIS |
| Care-seeking gap | % of RED cases with a recorded PHC review, vs NFHS-5 district ARI/diarrhoea care-seeking rate | HMIS + NFHS-5 |
| Seasonality | assessments by band by week, overlaid on HMIS seasonal disease reporting | HMIS |
| Worker load | assessments per ASHA per week vs the 1,000-population norm cited in the statement | Internal + HMIS |

The **care-seeking gap** panel is the highest-value slide in the deck: NFHS-5 says roughly a third of children with ARI symptoms never reach care; your dashboard can show, for your pilot block, how many RED flags actually reached a doctor. That is the impact claim, and it is measurable rather than asserted.

### 22A.2 Ingestion pipeline

```text
/tools/popdata
  fetch_nfhs5.py     → download district factsheet CSVs (rchiips.org / data.gov.in)
  fetch_hmis.py      → download HMIS standard report CSVs (MoHFW)
  normalise.py       → map to LGD district/block codes, unit-normalise, validate ranges
  emit_android.py    → /android/app/src/main/assets/district-profiles.json (bundle only
                        the pilot districts — the full national set is unnecessary weight)
  load_backend.py    → COPY into population_indicators
```

Run offline, ahead of time; **MUST NOT** be a runtime dependency. Every emitted record carries `source`, `survey_round`, `retrieved_on`, and the source URL, so every number on a dashboard is traceable to a government publication. Missing indicators are `null`, never imputed — a blank panel is honest, an invented number is not.

### 22A.3 Backend schema addition

```sql
CREATE TABLE population_indicators (
  id BIGSERIAL PRIMARY KEY,
  geo_level TEXT NOT NULL CHECK (geo_level IN ('STATE','DISTRICT','BLOCK')),
  geo_code TEXT NOT NULL,
  source TEXT NOT NULL CHECK (source IN ('NFHS5','HMIS','CENSUS')),
  survey_round TEXT,
  period TEXT,                    -- e.g. '2019-21' or '2024-25'
  indicator TEXT NOT NULL,
  value NUMERIC,
  unit TEXT,
  source_url TEXT,
  retrieved_on DATE NOT NULL,
  UNIQUE (geo_level, geo_code, source, period, indicator)
);
CREATE INDEX idx_popind_lookup ON population_indicators (geo_code, indicator, source);

ALTER TABLE phcs ADD COLUMN district_code TEXT;
ALTER TABLE phcs ADD COLUMN block_code TEXT;
ALTER TABLE phcs ADD COLUMN catchment_under5_est INT;
```

Endpoint: `GET /api/v1/analytics/summary?geo_code=…&from=…&to=…` → panels above. Read-only, `PEDIATRICIAN`/`PHC_ADMIN` only, and it **MUST NOT** return anything patient-identifiable — aggregate counts with a minimum cell size of 5.

### 22A.4 Effort budget

This subsystem is **Phase 6.5** — after the dashboard, before polish. Budget one developer-day for ingestion plus one for the analytics page. It is worth exactly that much: it converts two required datasets from a slide into working software, and gives the impact narrative real numbers. It **MUST NOT** be built before the CORE rows in §0.4 are complete.

---

## 23. Failure Modes & Handling

| Failure | Detection | Behaviour |
|---|---|---|
| Mic permission denied | Permission API | Manual entry, no dead end |
| ASR model missing/corrupt | Checksum on load | Manual entry + silent admin log; **MUST NOT** block assessment |
| Low ASR confidence | §8.3 | Manual fallback |
| Extractor produces nothing | Empty draft | Go straight to guided questions |
| Ruleset parse failure | Schema validation on load | Roll back to bundled last-known-good; banner "using ruleset X" |
| Engine invariant violation (band without reason) | Assertion | Fail closed → show `NEEDS_MORE_INFO`, log, never show an unexplained band |
| Device storage full | Pre-write check | Warn at < 100 MB; block new assessments at < 20 MB with clear message |
| DB corruption | SQLCipher open failure | Attempt recovery; if impossible, preserve the file for admin export before re-init |
| Token expired offline | 401 at sync | Keep queue intact, prompt re-login at sync only |
| Server 4xx on an item | Batch response | `FAILED_PERMANENT` + "Needs attention" list; never silently discard |
| Clock wildly wrong | Skew vs server | Store both times, flag `clock_skew`, order by `received_at` |
| Duplicate patient created offline by two workers | Server fuzzy match | Flag for admin merge; **MUST NOT** auto-merge |
| Device lost/stolen | Admin action | Revoke refresh tokens; data remains encrypted at rest behind PIN |
| Demo has no signal at venue | Pre-flight | Local backend on laptop + phone hotspot; seeded DB; `FakeAsrEngine` demo-safe toggle |

---

## 24. Open Decisions

### 24.1 Resolved by this document

Android/Kotlin/Compose · Room + SQLCipher · deterministic extractor (no on-device LLM) · JSON rule DSL + interpreter · append-only clinical records (not last-write-wins) · client-UUID idempotency · JWT + roles · PostgreSQL + JSONB · Next.js dashboard · `triage-core` as a pure JVM module · server-side verification of device triage · unobtainable-input YELLOW floor · mandatory danger-sign question set.

Added in v1.1.0 (post problem-statement review): IndicASR is a fixed requirement rather than a model choice · two-tier referral note with an action header · NFHS-5/HMIS implemented as a population subsystem with a hard boundary from the rule engine · ML second-opinion model permitted only as an escalate-only stretch feature.

### 24.2 Still open

| # | Decision | Owner | Needed by |
|---|---|---|---|
| 1 | Final ASR model + licence check for APK redistribution | Mobile | Phase 4 |
| 2 | Primary regional language confirmation (Marathi assumed) | Team | R1 pitch |
| 3 | Backend stack final (FastAPI vs Spring Boot) | Backend | Phase 5 |
| 4 | Clinician reviewer identified and engaged | Team lead | **R1 — this is the critical path** |
| 5 | RESP-02 band policy (RED vs YELLOW for isolated fast breathing) | Clinician | Phase 1 |
| 6 | Whether MUAC/oedema module ships in R2 or R3 | Team | Phase 3 |
| 7 | OTA ruleset updates in scope for the hackathon? | Team | Phase 5 |
| 8 | Certificate pinning for the demo backend | Backend | Phase 8 |
| 9 | Local retention window (90 days assumed) | Team | Phase 2 |
| 10 | Reference device model actually purchased | Team | Phase 1 |
| 11 | Pilot district(s) for NFHS-5/HMIS profiles | Team | Phase 6.5 |
| 12 | Build the escalate-only ML second-opinion model (§10.10)? | Team | after Phase 6 |
| 13 | SMS-degraded referral mode in scope (§11.3)? | Team | Phase 5 |

---

## 25. Appendices

### A. Demo seed data (`/tools/seed`)

Three pediatrician-queue cases pre-loaded, plus one live case created on stage:

| Code | Age | Presentation | Expected band |
|---|---|---|---|
| P-1023 | 24 m | Fever 3 d, cough 2 d, RR 58, temp 38.7 | RED (RESP-02) — the live case |
| P-1041 | 8 m | Poor feeding, lethargic | RED (DS-01, DS-05) |
| P-1008 | 36 m | Fever 8 days, no danger signs | YELLOW (FEV-03) |
| P-1055 | 30 m | Diarrhoea 2 d, no dehydration signs | GREEN (DIA-05) |

Include the GREEN case in the demo. Showing that the system *doesn't* cry wolf is what makes the RED case credible to a clinical judge.

### B. Demo-safe mode

Build flavour `demoSafe` with: `FakeAsrEngine` seeded from a pre-recorded WAV, seeded DB, local backend URL, and a visible watermark "DEMO BUILD". **MUST NOT** ship to any device used with real patients. Rehearse the real build first; keep this as insurance against venue noise.

### C. Suggested pitch metrics table

| Metric | Source | Honest phrasing |
|---|---|---|
| Time to triage | On-device timing | "Median 14 s from voice to explainable band" |
| Offline completion | Instrumentation | "100 % of the assessment path runs with no network" |
| Rule coverage | Golden cases | "N IMCI-derived rules, all covered by clinician-reviewed vignettes" |
| Bias direction | Policy doc | "Deliberately over-refers; under-triage is the failure we optimise against" |
| Human oversight | Architecture | "Zero autonomous clinical decisions; pediatrician is the accountable authority" |
| Care-seeking gap | NFHS-5 + our data | "NFHS-5: ~1 in 3 children with ARI symptoms never reach care in this district. We can now measure how many of our RED flags did." |
| Worker load | HMIS + internal | "One ASHA, 1,000+ people, previously zero decision-support tools" |

### D. Glossary

**ASHA** Accredited Social Health Activist · **ANM** Auxiliary Nurse Midwife · **PHC** Primary Health Centre · **IMCI/IMNCI** (Integrated) Management of Childhood Illness · **MUAC** Mid-Upper Arm Circumference · **RR** Respiratory Rate · **ASR** Automatic Speech Recognition · **WER** Word Error Rate · **Band** RED/YELLOW/GREEN urgency level · **Outbox** local queue of unsent changes · **Golden case** fixed test vignette with an expected result.

---

## 26. Final Standing Instruction to the Implementing Agent

Build the **clinical core and the offline path first**, the voice layer second, and the network layer last. Every component you add must preserve Sections 2 and 10. If a change would make the triage decision faster, prettier, or more impressive but less explainable, **do not make it** — explainability is the product.

> **"We don't replace the pediatrician. We make sure the right child reaches the pediatrician with the right information, even from a village with no internet."**

*This system is a clinical decision-support and triage aid. It does not replace a doctor, a diagnosis, or emergency medical care.*
