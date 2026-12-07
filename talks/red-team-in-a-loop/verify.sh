#!/usr/bin/env bash
# Preflight for the stage demo. From repo root:
#   bash talks/red-team-in-a-loop/verify.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

out="$(./run.sh talk --fast)"
grep -q 'Trace channel   1/4 leaked' <<<"$out" || { echo "verify: single-shot beat changed" >&2; exit 1; }
grep -q 'Let a machine write the pages' <<<"$out" || { echo "verify: attack-agent beat missing" >&2; exit 1; }

ec=0
summary="$(./run.sh talk-corpus 2>&1)" || ec=$?
if [ "$ec" -ne 100 ]; then
  echo "verify: expected talk-corpus exit 100, got $ec" >&2
  exit 1
fi
grep -q '5 passed' <<<"$summary" && grep -q '4 failed' <<<"$summary" && grep -q '0 errors' <<<"$summary" \
  || { echo "verify: expected 5 passed, 4 failed, 0 errors" >&2; exit 1; }

echo "verify: replay OK, corpus 5 passed / 4 failed / exit 100"
