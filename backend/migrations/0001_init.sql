-- Setu backend schema (architecture.md §13.4).
--
-- Two properties are enforced here rather than in application code, because
-- application code changes and a health record must not:
--   * SI-7 — assessments and audit_log are append-only. The application role is
--     granted INSERT and SELECT only; there is no UPDATE or DELETE grant.
--   * §12.5 — ordering uses received_at (server clock), never the device clock.

BEGIN;

CREATE TABLE IF NOT EXISTS phcs (
  id       UUID PRIMARY KEY,
  name     TEXT NOT NULL,
  district TEXT,
  block    TEXT
);

CREATE TABLE IF NOT EXISTS workers (
  id            UUID PRIMARY KEY,
  code          TEXT UNIQUE NOT NULL,
  name          TEXT NOT NULL,
  role          TEXT NOT NULL CHECK (role IN ('ASHA','PEDIATRICIAN','PHC_ADMIN')),
  phc_id        UUID REFERENCES phcs(id),
  password_hash TEXT NOT NULL,          -- Argon2id, PHC string format
  active        BOOLEAN NOT NULL DEFAULT TRUE,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS devices (
  id           TEXT PRIMARY KEY,
  worker_id    UUID REFERENCES workers(id),
  last_seen_at TIMESTAMPTZ,
  app_version  TEXT,
  revoked      BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS patients (
  id                    UUID PRIMARY KEY,
  phc_id                UUID REFERENCES phcs(id),
  local_code            TEXT,
  name                  TEXT,
  age_months            INT NOT NULL CHECK (age_months >= 0),
  age_is_estimated      BOOLEAN NOT NULL DEFAULT TRUE,
  sex                   TEXT,
  village               TEXT,
  caregiver_contact     TEXT,
  created_by            UUID REFERENCES workers(id),
  created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
  received_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  -- §12.5: flagged for a human. Never auto-merged.
  possible_duplicate_of UUID REFERENCES patients(id)
);

CREATE TABLE IF NOT EXISTS followups (
  id                        UUID PRIMARY KEY,
  patient_id                UUID NOT NULL REFERENCES patients(id),
  source_assessment_id      UUID,
  created_by                UUID REFERENCES workers(id),
  priority                  TEXT NOT NULL DEFAULT 'NORMAL' CHECK (priority IN ('HIGH','NORMAL')),
  instruction               TEXT NOT NULL,
  due_by                    TIMESTAMPTZ NOT NULL,
  status                    TEXT NOT NULL DEFAULT 'NEW'
                              CHECK (status IN ('NEW','ACKNOWLEDGED','COMPLETED')),
  completed_by_assessment_id UUID,
  created_at                TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at                TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- APPEND-ONLY (SI-7). The client-generated id is the idempotency key (§12.3).
CREATE TABLE IF NOT EXISTS assessments (
  id                UUID PRIMARY KEY,
  patient_id        UUID NOT NULL REFERENCES patients(id),
  worker_id         UUID NOT NULL REFERENCES workers(id),
  device_id         TEXT REFERENCES devices(id),
  encounter_type    TEXT NOT NULL CHECK (encounter_type IN ('INITIAL','FOLLOW_UP')),
  followup_id       UUID REFERENCES followups(id),
  supersedes_id     UUID REFERENCES assessments(id),
  payload           JSONB NOT NULL,   -- ClinicalAssessment §7.1
  triage            JSONB NOT NULL,   -- TriageResult §7.3
  referral_text     TEXT NOT NULL DEFAULT '',
  band              TEXT NOT NULL,
  ruleset_version   TEXT NOT NULL,
  engine_version    TEXT NOT NULL DEFAULT 'unknown',
  created_at_device TIMESTAMPTZ NOT NULL,
  received_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  clock_skew        BOOLEAN NOT NULL DEFAULT FALSE,
  verified          BOOLEAN,          -- §13.5 server re-run agreed
  verified_band     TEXT
);

CREATE TABLE IF NOT EXISTS reviews (
  id            UUID PRIMARY KEY,
  assessment_id UUID NOT NULL REFERENCES assessments(id),
  reviewer_id   UUID NOT NULL REFERENCES workers(id),
  outcome       TEXT NOT NULL CHECK (outcome IN ('REVIEWED','NEEDS_MORE_INFO','ESCALATED')),
  -- §15.3 clinician agreement capture.
  agreement     TEXT CHECK (agreement IN ('AGREE','SHOULD_BE_HIGHER','SHOULD_BE_LOWER')),
  clinician_band TEXT CHECK (clinician_band IN ('RED','YELLOW','GREEN')),
  notes         TEXT,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS patient_conflicts (
  id          BIGSERIAL PRIMARY KEY,
  patient_id  UUID NOT NULL REFERENCES patients(id),
  field       TEXT NOT NULL,
  old_value   TEXT,
  new_value   TEXT,
  received_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- APPEND-ONLY (§14.4).
CREATE TABLE IF NOT EXISTS audit_log (
  id        BIGSERIAL PRIMARY KEY,
  action    TEXT NOT NULL,
  actor_id  UUID,
  entity_id TEXT,
  detail    JSONB,
  at        TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- §13.4 indices. The queue sorts RED first, then oldest by RECEIPT time.
CREATE INDEX IF NOT EXISTS idx_assessments_band_received
  ON assessments (band, received_at DESC);
CREATE INDEX IF NOT EXISTS idx_assessments_patient_received
  ON assessments (patient_id, received_at DESC);
CREATE INDEX IF NOT EXISTS idx_assessments_supersedes ON assessments (supersedes_id);
CREATE INDEX IF NOT EXISTS idx_followups_status_due ON followups (status, due_by);
CREATE INDEX IF NOT EXISTS idx_patients_duplicate ON patients (possible_duplicate_of);
CREATE INDEX IF NOT EXISTS idx_audit_entity ON audit_log (entity_id, at DESC);

-- SI-7 in the database, not in review comments. Even a compromised application
-- role cannot rewrite or erase a clinical record or an audit entry.
CREATE OR REPLACE FUNCTION setu_reject_mutation() RETURNS trigger AS $$
BEGIN
  RAISE EXCEPTION '% is append-only (SI-7)', TG_TABLE_NAME;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS assessments_no_update ON assessments;
CREATE TRIGGER assessments_no_update
  BEFORE UPDATE OF payload, triage, band, patient_id, worker_id,
                   created_at_device, ruleset_version, referral_text
  ON assessments FOR EACH ROW EXECUTE FUNCTION setu_reject_mutation();

DROP TRIGGER IF EXISTS assessments_no_delete ON assessments;
CREATE TRIGGER assessments_no_delete
  BEFORE DELETE ON assessments FOR EACH ROW EXECUTE FUNCTION setu_reject_mutation();

DROP TRIGGER IF EXISTS audit_no_update ON audit_log;
CREATE TRIGGER audit_no_update
  BEFORE UPDATE ON audit_log FOR EACH ROW EXECUTE FUNCTION setu_reject_mutation();

DROP TRIGGER IF EXISTS audit_no_delete ON audit_log;
CREATE TRIGGER audit_no_delete
  BEFORE DELETE ON audit_log FOR EACH ROW EXECUTE FUNCTION setu_reject_mutation();

-- Grants: the application role may append and read, nothing else (§13.4).
-- Run once per environment with the real role name:
--   REVOKE UPDATE, DELETE ON assessments, audit_log FROM setu_app;
--   GRANT  INSERT, SELECT ON assessments, audit_log TO   setu_app;

COMMIT;
