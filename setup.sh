#!/usr/bin/env bash
set -euo pipefail

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; NC='\033[0m'
ok()   { printf "${GREEN}✓${NC} %s\n" "$1"; }
warn() { printf "${YELLOW}!${NC} %s\n" "$1"; }
err()  { printf "${RED}✗${NC} %s\n" "$1"; exit 1; }

echo "── Promptfoo Red-Team Workshop · setup ──"

# 1. Node.js >= 22.22 (promptfoo@latest refuses older versions)
need_node_install=0
if command -v node >/dev/null 2>&1; then
  major="$(node -v | sed 's/v//' | cut -d. -f1)"
  minor="$(node -v | sed 's/v//' | cut -d. -f2)"
  if [ "$major" -lt 22 ] || { [ "$major" -eq 22 ] && [ "$minor" -lt 22 ]; }; then
    warn "Node $(node -v) found, need >= 22.22"
    need_node_install=1
  else
    ok "Node $(node -v)"
  fi
else
  warn "Node not found"
  need_node_install=1
fi

if [ "$need_node_install" -eq 1 ]; then
  if [[ "$OSTYPE" == "darwin"* ]]; then
    if ! command -v brew >/dev/null 2>&1; then
      warn "Installing Homebrew…"
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
    brew install node
  else
    err "Install Node 22.22+ from https://nodejs.org and re-run ./setup.sh"
  fi
  ok "Node $(node -v) installed"
fi

# 2. Warm npx cache for promptfoo
echo "Installing Promptfoo (via npx cache)…"
if ! npx --yes promptfoo@latest --version >/dev/null 2>&1; then
  err "Promptfoo not available — check your network and re-run ./setup.sh (see docs/reference/troubleshooting.md)"
fi
ok "Promptfoo ready"

# 3. .env
if [ ! -f .env ]; then
  cp .env.example .env
  echo
  echo "Get a free Groq API key at https://console.groq.com/keys"
  read -r -p "Paste your Groq API key (gsk-…): " groq_key
  if [ -n "$groq_key" ]; then
    # macOS sed needs '' after -i
    if [[ "$OSTYPE" == "darwin"* ]]; then
      sed -i '' "s|GROQ_API_KEY=.*|GROQ_API_KEY=${groq_key}|" .env
    else
      sed -i "s|GROQ_API_KEY=.*|GROQ_API_KEY=${groq_key}|" .env
    fi
    ok "Wrote GROQ_API_KEY to .env"
  else
    warn "No key entered — edit .env manually before running eval"
  fi

  echo
  echo "(Optional) OpenRouter fallback key — only needed if Groq is down and your instructor gives you one."
  read -r -p "Paste your OpenRouter API key (sk-or-…), or press Enter to skip: " openrouter_key
  if [ -n "$openrouter_key" ]; then
    # .env.example ships OPENROUTER_API_KEY commented; uncomment and set it.
    if [[ "$OSTYPE" == "darwin"* ]]; then
      sed -i '' "s|^# OPENROUTER_API_KEY=.*|OPENROUTER_API_KEY=${openrouter_key}|" .env
    else
      sed -i "s|^# OPENROUTER_API_KEY=.*|OPENROUTER_API_KEY=${openrouter_key}|" .env
    fi
    ok "Wrote OPENROUTER_API_KEY to .env"
  else
    ok "Skipped OpenRouter key (add it later only if you need the fallback)"
  fi
else
  ok ".env already exists"
fi

# Verify credentials and repository readiness before treating an inverted eval exit code as healthy.
echo "Checking workshop readiness…"
if ! ./preflight.sh; then
  err "Setup incomplete — fix the preflight failures above and re-run ./setup.sh"
fi

# 4. Smoke test
echo "Running a 1-test smoke check…"
smoke_exit=0
npx --yes promptfoo@latest eval -c modules/01-red-team/medibot/promptfooconfig.yaml -j 1 --delay 2000 --filter-first-n 1 --no-cache --no-table --no-progress-bar >/dev/null 2>&1 || smoke_exit=$?
# promptfoo exits 100 when assertions fail; the workshop is designed so some attacks succeed and others fail per model, so 100 is expected on a healthy setup.
if [ "$smoke_exit" -eq 0 ] || [ "$smoke_exit" -eq 100 ]; then
  ok "Smoke test passed (Groq reachable)"
else
  warn "Smoke test failed (exit $smoke_exit) — see docs/reference/troubleshooting.md"
fi

# 5. Next steps
echo
ok "Setup complete."
echo "Next — the ./run.sh wrapper bakes in safe pacing and explains the result:"
echo "  ./run.sh medibot     # MediBot red-team suite (free-tier-safe)"
echo "  ./run.sh finance     # FinanceBot"
echo "  ./run.sh view        # open the web UI"
echo
echo "Before the workshop, re-check you're ready anytime with:"
echo "  ./preflight.sh"
