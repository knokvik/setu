#!/usr/bin/env bash
# Phase 0.4 — dependency guard.
#
# SI-1 requires the triage decision to be a pure function. This guard fails CI
# if the clinical core ever gains a Flutter, dart:io, database, or transport
# dependency. Uses grep (not rg) because ripgrep is NOT preinstalled on GitHub
# runners; with `rg` the old guard silently passed even when violated.
set -euo pipefail

PURE_PACKAGES=("packages/core_triage" "packages/core_model" "packages/core_referral" "packages/core_extraction")
# Anchored to real directives so a doc comment mentioning dart:io is not a failure.
FORBIDDEN_IMPORTS="^[[:space:]]*(import|export)[[:space:]]+['\"](package:flutter|dart:io|dart:ui|package:drift|package:http|package:dio|package:path_provider|package:shared_preferences|package:sqflite)"
FORBIDDEN_DEPS='^[[:space:]]*(flutter|drift|drift_flutter|dio|http|path_provider|shared_preferences|sqflite|flutter_riverpod):'

status=0

for pkg in "${PURE_PACKAGES[@]}"; do
  [ -d "$pkg" ] || continue

  if grep -rEn "$FORBIDDEN_IMPORTS" "$pkg/lib" 2>/dev/null; then
    echo "::error::$pkg/lib imports a forbidden dependency (SI-1: the clinical core must stay pure)."
    status=1
  fi

  # Only inspect the runtime `dependencies:` block; dev_dependencies may use IO.
  if [ -f "$pkg/pubspec.yaml" ] && \
     awk '/^dependencies:/{f=1;next} /^[a-z_]+:/{f=0} f' "$pkg/pubspec.yaml" | grep -qE "$FORBIDDEN_DEPS"; then
    echo "::error::$pkg/pubspec.yaml declares a forbidden runtime dependency (SI-1)."
    status=1
  fi
done

# SI-11: no population dataset may be reachable from the clinical core.
if grep -rEn "^[[:space:]]*(import|export).*(district.profiles|nfhs|hmis)" packages/core_triage/lib packages/core_model/lib 2>/dev/null; then
  echo "::error::SI-11 violation: population data referenced from the clinical core."
  status=1
fi

if [ "$status" -eq 0 ]; then
  echo "OK: clinical core is pure (SI-1, SI-11)."
fi
exit "$status"
