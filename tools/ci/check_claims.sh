#!/usr/bin/env bash
# SI-10 positioning guard + §20 log-redaction guard.
#
# The words "diagnosis"/"prescribe"/"treatment" MUST NOT appear as system
# claims in user-facing strings, and clinical values MUST NOT be logged.
set -euo pipefail

status=0

# 1. SI-10 — no diagnosis/prescription claims in user-facing ARB strings.
#    Negated phrasing ("Not a diagnosis") is the required disclaimer, so only
#    flag affirmative claims.
if [ -d lib/l10n ]; then
  if grep -rEni '"[^"]*\b(we diagnose|diagnoses your|prescribes?|prescription|treatment plan|neural triage model)\b' lib/l10n/*.arb 2>/dev/null; then
    echo "::error::SI-10 violation: a user-facing string makes a diagnosis/prescription claim."
    status=1
  fi
fi

# 2. §20 — clinical payloads must never reach logs.
if grep -rEn '(print|debugPrint|log)\([^)]*(payloadJson|clinicalJson|triageJson|transcript|caregiverContact|patient\.name)' lib 2>/dev/null; then
  echo "::error::Log-redaction violation: clinical content passed to a logging call."
  status=1
fi

# 3. The rule engine MUST NOT be described as a trained/neural model (§10.9).
if grep -rEni 'neural triage model|our ai diagnoses|ai-diagnosed' lib docs README.md 2>/dev/null; then
  echo "::error::§10.9 violation: the deterministic engine is described as a neural model."
  status=1
fi

if [ "$status" -eq 0 ]; then
  echo "OK: positioning (SI-10) and log-redaction guards pass."
fi
exit "$status"
