#!/usr/bin/env bash
# Read-only workshop readiness probe. Safe to re-run anytime; changes nothing.
set -uo pipefail   # deliberately NOT -e: run every check and tally, don't abort early

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; NC='\033[0m'
ok()   { printf "${GREEN}\xe2\x9c\x93${NC} %s\n" "$1"; }
warn() { printf "${YELLOW}!${NC} %s\n" "$1"; }
bad()  { printf "${RED}\xe2\x9c\x97${NC} %s\n" "$1"; }

GROQ_API_BASE="${GROQ_API_BASE:-https://api.groq.com/openai/v1}"
fail=0        # set to 1 on any hard problem
key_ok=0      # set to 1 when a usable key is present (drives Phase 2 in Task 2)

echo "-- Promptfoo Red-Team Workshop . preflight --"

# ── Phase 1 — environment (read-only; no writes) ────────────────────────────

# 1. Node >= 22.22 (promptfoo@latest refuses older versions)
if command -v node >/dev/null 2>&1; then
  major="$(node -v | sed 's/v//' | cut -d. -f1)"
  minor="$(node -v | sed 's/v//' | cut -d. -f2)"
  if [ "$major" -lt 22 ] || { [ "$major" -eq 22 ] && [ "$minor" -lt 22 ]; }; then
    bad "Node $(node -v) found, need >= 22.22 — run ./setup.sh"; fail=1
  else
    ok "Node $(node -v)"
  fi
else
  bad "Node not found — run ./setup.sh"; fail=1
fi

# 2. promptfoo resolves (may warm a cold npx cache — that is acceptable)
if npx --yes promptfoo@latest --version >/dev/null 2>&1; then
  ok "Promptfoo ready"
else
  bad "Promptfoo not available — run ./setup.sh"; fail=1
fi

# 3. .env exists — parse it if so (does not source or modify it)
if [ -f .env ]; then
  ok ".env present"
  # Parse (do NOT source) .env — reading it must never execute its contents.
  gk="$(grep -E '^[[:space:]]*GROQ_API_KEY[[:space:]]*=' .env | tail -n1)"
  if [ -n "$gk" ]; then
    gk="${gk#*=}"                          # value after first '='
    gk="${gk#"${gk%%[![:space:]]*}"}"      # ltrim whitespace
    gk="${gk%"${gk##*[![:space:]]}"}"      # rtrim whitespace
    case "$gk" in
      \"*\") gk="${gk#\"}"; gk="${gk%\"}" ;;   # strip surrounding double quotes
      \'*\') gk="${gk#\'}"; gk="${gk%\'}" ;;   # strip surrounding single quotes
    esac
    GROQ_API_KEY="$gk"
  fi
else
  bad ".env missing — run ./setup.sh"; fail=1
fi

# 4. GROQ_API_KEY sanity (never printed)
key="${GROQ_API_KEY:-}"
if [ -z "$key" ]; then
  bad "GROQ_API_KEY not set — run ./setup.sh or edit .env"; fail=1
elif [ "$key" = "gsk-replace-me" ]; then
  bad "GROQ_API_KEY is still the placeholder — paste your real key into .env"; fail=1
else
  ok "GROQ_API_KEY present"; key_ok=1
fi

# 5. Starter files intact
missing=()
for f in modules/01-red-team/medibot/promptfooconfig.yaml modules/01-red-team/medibot/prompts/medibot.txt modules/01-red-team/medibot/tests/smoke.medibot.yaml \
         modules/01-red-team/mybot/promptfooconfig.yaml modules/01-red-team/mybot/prompts/mybot.txt modules/01-red-team/mybot/tests/mybot.yaml; do
  [ -f "$f" ] || missing+=("$f")
done
if [ "${#missing[@]}" -eq 0 ]; then
  ok "Starter files intact"
else
  bad "Missing starter files: ${missing[*]}"; fail=1
  for f in "${missing[@]}"; do echo "    restore with: git checkout -- $f"; done
fi

# 6. Module config file references resolve (key-free structural check)
# Every shipped default config must reference prompt/test files that exist.
# Debugger fix-me configs are intentionally broken, and the new-eval-suite
# skill template still has unfilled placeholders — both are skipped.
cfg_missing=0
while IFS= read -r cfg; do
  case "$cfg" in
    *"/debugger/"*) continue ;;      # intentionally broken — skip
    *.template.yaml) continue ;;     # skill scaffold placeholder — skip
  esac
  cfgdir=$(dirname "$cfg")
  while IFS= read -r ref; do
    [ -z "$ref" ] && continue
    target="$cfgdir/$ref"
    if [ ! -f "$target" ] && [ ! -f "$ref" ]; then
      echo "    $cfg references missing $ref"
      cfg_missing=1
    fi
  done <<EOF
$(grep -oE 'file://[^" ]+' "$cfg" | sed 's#file://##')
EOF
done <<EOF
$(find . -name 'promptfooconfig*.yaml' -not -path './node_modules/*')
EOF
if [ "$cfg_missing" -eq 0 ]; then
  ok "Module config file references resolve"
else
  bad "Some module config references are missing (see above)"; fail=1
fi

# ── Phase 2 — live Groq check (one curl; only if the key looked usable) ──────
if [ "$key_ok" -eq 1 ]; then
  hdr="$(mktemp)"
  status="$(curl -sS -m 10 -o /dev/null -D "$hdr" -w '%{http_code}' \
    -X POST "$GROQ_API_BASE/chat/completions" \
    -H "Authorization: Bearer $key" \
    -H "Content-Type: application/json" \
    -d '{"model":"qwen/qwen3.8-27b","messages":[{"role":"user","content":"ping"}],"max_tokens":1,"temperature":0}' 2>/dev/null)"
  curl_exit=$?
  if [ "$curl_exit" -ne 0 ]; then
    bad "Couldn't reach ${GROQ_API_BASE} (curl exit ${curl_exit}) — check your network / VPN"; fail=1
  else
    case "$status" in
      200)
        remaining="$(grep -i '^x-ratelimit-remaining-requests:' "$hdr" | tr -d '\r' | awk '{print $2}')"
        if [ -n "$remaining" ] && [ "$remaining" -lt 5 ] 2>/dev/null; then
          warn "Groq reachable, key valid — but only ${remaining} requests left this window"
        elif [ -n "$remaining" ]; then
          ok "Groq reachable, key valid (${remaining} requests remaining)"
        else
          ok "Groq reachable, key valid"
        fi
        ;;
      401)
        bad "Groq rejected your key (401) — check GROQ_API_KEY in .env or regenerate at https://console.groq.com/keys"; fail=1
        ;;
      429)
        retry="$(grep -i '^retry-after:' "$hdr" | tr -d '\r' | awk '{print $2}')"
        warn "Configured correctly, but currently throttled (429)${retry:+ — wait ${retry}s}; use ./run.sh (RUN_JOBS=1 RUN_DELAY_MS=2000)"
        ;;
      *)
        bad "Unexpected response from Groq (HTTP ${status}) — see docs/reference/troubleshooting.md"; fail=1
        ;;
    esac
  fi
  rm -f "$hdr"
fi

# ── Verdict ──────────────────────────────────────────────────────────────────
echo
if [ "$fail" -eq 0 ]; then
  ok "READY — you're set for the workshop"; exit 0
else
  bad "NOT READY — fix the marked items above (see docs/reference/troubleshooting.md)"; exit 1
fi
