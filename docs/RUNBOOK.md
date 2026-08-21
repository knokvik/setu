# Runbook — running Setu end to end

Everything the software can do for itself, it does. This file lists only what a
human has to do, and why.

---

## 1. What runs with no setup at all

The **device app works standalone**. No server, no login, no network:

```bash
flutter run
```

Assessment → band → referral → saved, encrypted, queued. This is SI-8, and it is
the demo you can always give. Voice currently produces a canned transcript (see
§5) — the manual path is complete and real.

---

## 2. Backend

### 2.1 Database

Postgres 13+ with the `pgcrypto` extension (the reviews table uses
`gen_random_uuid()`).

```bash
createdb setu
psql setu -c 'CREATE EXTENSION IF NOT EXISTS pgcrypto;'
psql setu -f backend/migrations/0001_init.sql
```

**Manual step — grants.** The migration installs append-only triggers, but the
role grants must be applied per environment with your real role name (SI-7):

```sql
REVOKE UPDATE, DELETE ON assessments, audit_log FROM setu_app;
GRANT  INSERT, SELECT ON assessments, audit_log TO   setu_app;
```

Without a `DATABASE_URL` the server runs on an in-memory repository. That is
fine for a demo and loses everything on restart; it will say so on startup.

### 2.2 Run it

```bash
cd backend
export SETU_JWT_SECRET="$(openssl rand -base64 48)"
export DATABASE_URL="postgres://user:password@localhost:5432/setu"
dart run bin/server.dart
```

The server refuses to start without a 32-character secret, or with an
unparseable ruleset. Both are deliberate.

### 2.3 Create accounts

**Manual step — there is no self-signup.** A login grants access to children's
clinical records, so accounts are provisioned by an administrator:

```bash
cd backend
export DATABASE_URL="postgres://user:password@localhost:5432/setu"
dart run bin/seed.dart --code W-114 --name "Sunita D."   --role ASHA          --password '...' --phc "Kondhwa PHC"
dart run bin/seed.dart --code D-1   --name "Dr Rao"      --role PEDIATRICIAN  --password '...' --phc "Kondhwa PHC"
```

Passwords are Argon2id-hashed and never stored in plain text. Record them when
you create them.

---

## 3. Dashboard

```bash
cd dashboard
flutter run -d chrome --dart-define=SETU_API=http://localhost:8080/
```

Sign in with the `PEDIATRICIAN` account. An `ASHA` token is rejected by the
server on every case route — the dashboard hiding a button is not authorisation.

---

## 4. Connecting the phone

In the app: **the sync chip → Sync status → Connect to PHC**, then enter the
server address and the ASHA's worker code and password.

This is optional. Cases queue locally either way; signing in only lets them
leave the phone.

### Android permissions

`RECORD_AUDIO` is requested at runtime by the app. On a physical device, grant
it when prompted.

---

## 5. Manual work that is not a command

These cannot be automated and are not optional before anything is presented as
clinically meaningful.

| # | What | Why it is not automatable |
|---|---|---|
| 1 | **Clinical sign-off of the ruleset** | `rules/imci-mvp-1.0.0.json` is `status: PENDING`, `reviewer: null`. A qualified clinician must check every threshold against the current WHO IMCI chart booklet and the state IMNCI adaptation. The open questions are listed in `docs/clinical/signoff.md`. Until then, the only defensible claim is *"passes 60 synthetic vignettes"* — never an accuracy claim. |
| 2 | **Native-speaker review of Hindi and Marathi** | Every clinical prompt, lexicon phrase and referral label I wrote carries `TODO(clinical)`. A question that reads wrong in Marathi produces a wrong answer; this is a safety issue, not polish. |
| 3 | **Choosing the ASR checkpoint** | See `docs/asr-decision.md`. The supplied 600M model is 623 MB and needs ~1.1 GB RAM, against §19 budgets of 180 MB and 700 MB. Someone has to decide: smaller IndicConformer variant, or side-loaded model plus a documented deviation. |
| 4 | **A reference device** | §19 says buy or emulate a ~₹8–10k, 3–4 GB Android phone early. Every performance budget is measured there, never on a flagship. |
| 5 | **§11.4 referral acceptance test** | Show a real doctor *only* the Tier-1 action header for each seed case and ask what they would still phone the ASHA about. If a reasonable question remains, the template is wrong. |
| 6 | **Postgres validation** | The Postgres repository has never run against a live database — only the in-memory implementation is covered by tests. Run §2.1 and exercise a full sync before trusting it. |

---

## 6. Verifying the build

```bash
tools/ci/check_core_purity.sh
tools/ci/check_claims.sh
cd packages/core_triage && dart test -r expanded    # the suite a judge can watch
flutter test
cd backend   && dart test
cd dashboard && flutter test
```
