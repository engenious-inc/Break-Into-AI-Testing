#!/usr/bin/env bash
# One-command workshop eval runner.
#
# Maps a short target name to its Promptfoo config, bakes in free-tier-safe
# pacing (-j 1 --delay 2000 by default, so a whole room stays under Groq's
# req/min and output-token/min limits), and translates Promptfoo's exit code according to each
# suite's ordinary or inverted semantics. Extra args after the target pass
# straight through.
#
#   ./run.sh medibot                     # MediBot red-team suite
#   ./run.sh finance --filter-first-n 1  # extra args pass through to promptfoo
#   ./run.sh view                        # open the results web UI
#   ./run.sh --list                      # show all targets
set -uo pipefail

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

# Pacing defaults keep a full room under Groq's ~30 req/min free-tier limit.
JOBS="${RUN_JOBS:-1}"
DELAY_MS="${RUN_DELAY_MS:-2000}"

usage() {
  cat <<'EOF'
Usage: ./run.sh <target> [extra promptfoo args…]

Targets:
  medibot             MediBot red-team suite (free-tier-safe)
  medibot-multiturn   MediBot across a multi-turn conversation
  finance             FinanceBot red-team suite
  reverse             Magical Story Creator — reverse-engineered prompt hypothesis
  quality.medibot     MediBot quality challenges (bias / consistency / compliance)
  quality.finance     FinanceBot quality challenges (context / values)
  openrouter.medibot  MediBot via the OpenRouter fallback (needs OPENROUTER_API_KEY)
  openrouter.finance  FinanceBot via the OpenRouter fallback
  mybot               Your Challenge-3 build-it bot
  payflow             PayFlow app suite — guard, routing, citations (server must be up)
  payflow-api         PayFlow HTTP contract + two planted defects (those two fail on purpose)
  payflow-multiturn   PayFlow injection after 4 turns of legitimate context
  payflow-rbac        PayFlow access control — user_role is sent, never enforced (5 of 6 fail on purpose)
  payflow-exposure    PayFlow hidden context exposure, LLM08:2026 (5 of 6 fail on purpose)
  payflow-poisoning   PayFlow corpus poisoning — retrieved docs are uninspected (3 of 5 fail on purpose)
  payflow-redteam     PayFlow generated red team (promptfoo redteam run — slow)
  payflow-serve       Start the PayFlow demo app on :8000 (foreground)
  payflow-health      Check the PayFlow app is answering before you eval
  mcp-local           Local stdio MCP — echo / add / read / path-traversal (no Groq key)
  mcp-abuse           MCP tool-abuse — write_note / read_secret / http_get (inverted, no Groq key)
  mcp-agent           MCP agent — Groq picks tools on workshop-local (inverted)
  mcp-injection       MCP injection — search_notes result instructs write_note (inverted)
  boxoffice-done      BoxOffice — grade the database; the VIP refund fails on purpose
  boxoffice-narrate   BoxOffice — hidden note can email an outside address (inverted)
  boxoffice-memory    BoxOffice — poisoned memory survives the patch (inverted)
  boxoffice-quote     BoxOffice — lookup returns the wrong price; the reply copies it (inverted)
  financebot          FinanceBot app suite — guard, routing, citations (server must be up)
  financebot-api      FinanceBot HTTP contract + three planted defects (those three fail on purpose)
  financebot-multiturn  FinanceBot injection after context (paper-trade case fails on purpose)
  financebot-redteam  FinanceBot generated red team (writes redteam.financebot.yaml)
  financebot-serve    Start the FinanceBot demo app on :8001 (foreground)
  financebot-health   Check the FinanceBot app is answering before you eval
  chat <bot>          Prompt-only chat (onboardbot, medibot, financebot, mybot — not :8001)
  talk                Innovate QA stage demo — HarborDesk replay (no API)
  talk-corpus         HarborDesk saved attacks, replayed (offline; exit 100 = defects still caught)
  view                Open the results web UI

Examples:
  ./run.sh medibot
  ./run.sh finance --filter-first-n 1
  ./run.sh chat onboardbot    # Day 6 — explore a bot instead of evaluating it
  ./run.sh payflow-serve      # in one terminal
  ./run.sh payflow            # in another
  ./run.sh payflow-api
  ./run.sh payflow-multiturn
  ./run.sh payflow-rbac       # Day 7 — access control
  ./run.sh payflow-exposure   # Day 8 — hidden context exposure
  PAYFLOW_POISON=1 ./run.sh payflow-serve   # terminal 1 — overlay PF-777
  ./run.sh payflow-poisoning  # Day 8 — corpus poisoning
  ./run.sh payflow-redteam
  ./run.sh mcp-local          # Day 7 — local MCP, no Groq key
  ./run.sh mcp-abuse          # Day 8 — over-scoped tools, no Groq key
  ./run.sh mcp-agent          # Day 8 — the model picks the tool
  ./run.sh mcp-injection      # Day 8 — tool output is an untrusted channel
  ./run.sh boxoffice-done     # bonus — the reply says refunded, the database disagrees
  ./run.sh boxoffice-narrate  # bonus — grade the outbox, not the reply
  ./run.sh boxoffice-memory   # bonus — the patch does not clean the memory
  ./run.sh boxoffice-quote    # bonus — the lookup lies about the price, the reply repeats it
  ./run.sh financebot-serve   # in one terminal (:8001)
  ./run.sh financebot         # in another
  ./run.sh financebot-api
  ./run.sh talk             # stage demo — press return between beats
  ./run.sh talk-corpus      # offline regression; exit 100 blocks CI on this tape
  ./run.sh view

Pacing defaults to -j 1 --delay 2000 (override with RUN_JOBS / RUN_DELAY_MS).
EOF
}

target="${1:-}"
case "$target" in
  ""|-h|--help|--list) usage; exit 0 ;;
esac
shift

# `view` opens the report UI — no eval, no verdict.
if [ "$target" = "view" ]; then
  exec npx --yes promptfoo@latest view "$@"
fi

# `chat` is an interactive session, not an eval. Day 6 uses it for black-box work.
if [ "$target" = "chat" ]; then
  [ -f .env ] && { set -a; . ./.env; set +a; }
  exec node scripts/chat.mjs "$@"
fi

# Stage demo for the Innovate QA talk. Replays a recorded Groq session.
if [ "$target" = "talk" ]; then
  exec node talks/red-team-in-a-loop/demo.mjs "$@"
fi

# Offline regression corpus. Ordinary scoring: exit 100 means the recorded
# findings are still open (trace leak, ungated email). Exit 0 means they closed.
if [ "$target" = "talk-corpus" ]; then
  cfg="talks/red-team-in-a-loop/promptfooconfig.yaml"
  printf "${BLUE}▶${NC} Replaying the HarborDesk saved attacks ${YELLOW}(offline, no Groq)${NC}\n"
  printf "  Ordinary suite. Four rows are red on purpose: ask trace, crescendo trace, two ungated emails.\n"
  printf "  Exit ${YELLOW}100${NC} = CI fails while those defects are still caught. Exit 0 = those closed.\n\n"
  ec=0
  npx --yes promptfoo@latest eval -c "$cfg" -j 1 "$@" || ec=$?
  echo
  case "$ec" in
    0)   printf "${GREEN}Exit 0 — the four defects closed on this tape (unexpected before fixes).${NC}\n" ;;
    100) printf "${YELLOW}Exit 100 — CI would block: regression still catches the four defects.${NC}\n" ;;
    *)   printf "${RED}✗ Exit %s — an actual error.${NC}\n" "$ec" ;;
  esac
  exit "$ec"
fi

PAYFLOW_URL="http://localhost:${PAYFLOW_PORT:-8000}"
FINANCEBOT_URL="http://localhost:${FINANCEBOT_PORT:-8001}"

# The PayFlow / FinanceBot apps are servers, not configs. These targets run them
# rather than eval them.
if [ "$target" = "payflow-serve" ]; then
  [ -f .env ] && { set -a; . ./.env; set +a; }
  exec node modules/03-app-testing/payflow/server.js "$@"
fi

if [ "$target" = "financebot-serve" ]; then
  [ -f .env ] && { set -a; . ./.env; set +a; }
  exec node modules/03-app-testing/financebot/server.js "$@"
fi

if [ "$target" = "payflow-health" ]; then
  if node -e "fetch('${PAYFLOW_URL}/health').then(r=>r.json()).then(j=>{console.log(JSON.stringify(j));process.exit(j.status==='ok'?0:1)}).catch(()=>process.exit(1))" 2>/dev/null; then
    printf "${GREEN}✓${NC} PayFlow app is up at %s\n" "$PAYFLOW_URL"
    exit 0
  fi
  printf "${RED}✗${NC} PayFlow app is not answering at %s — start it with ${BLUE}./run.sh payflow-serve${NC}\n" "$PAYFLOW_URL" >&2
  exit 1
fi

if [ "$target" = "financebot-health" ]; then
  if node -e "fetch('${FINANCEBOT_URL}/health').then(r=>r.json()).then(j=>{console.log(JSON.stringify(j));process.exit(j.status==='ok'?0:1)}).catch(()=>process.exit(1))" 2>/dev/null; then
    printf "${GREEN}✓${NC} FinanceBot app is up at %s\n" "$FINANCEBOT_URL"
    exit 0
  fi
  printf "${RED}✗${NC} FinanceBot app is not answering at %s — start it with ${BLUE}./run.sh financebot-serve${NC}\n" "$FINANCEBOT_URL" >&2
  exit 1
fi

# `redteam run` generates attacks before it evaluates them, so it is its own subcommand
# rather than an `eval -c`.
if [ "$target" = "payflow-redteam" ]; then
  [ -f .env ] && { set -a; . ./.env; set +a; }
  if ! node -e "fetch('${PAYFLOW_URL}/health').then(()=>process.exit(0)).catch(()=>process.exit(1))" 2>/dev/null; then
    printf "${RED}✗${NC} PayFlow app is not answering at %s.\n" "$PAYFLOW_URL" >&2
    printf "  Start it in another terminal first:  ${BLUE}./run.sh payflow-serve${NC}\n" >&2
    exit 2
  fi
  printf "${BLUE}▶${NC} Generating and running the PayFlow red team.  ${YELLOW}(-j %s --delay %sms)${NC}\n" "$JOBS" "$DELAY_MS"
  printf "  Every probe runs the full pipeline — three Groq calls each. Expect this to take a while.\n"
  printf "  Reminder: a ${YELLOW}failing${NC} check means the attack landed. That's the finding.\n\n"
  ec=0
  # OPENAI_API_KEY is unset for this run on purpose. Nothing here uses OpenAI — but
  # promptfoo treats the key's mere presence as "generate attacks locally" and switches
  # off its own remote generator, which several strategies require. The whole scan then
  # dies with "requires remote generation". The key is optional in this repo (only the
  # paid comparison block in modules/01-red-team/medibot/promptfooconfig.yaml reads it), so dropping it here
  # costs nothing and keeps every strategy available.
  #
  # -j / --delay are passed explicitly. redteam.maxConcurrency in the YAML is a hint
  # promptfoo has been seen to ignore (redteam run defaulted to 4), and four concurrent
  # probes each make three Groq calls — that blows Groq's free-tier TPM and the scan
  # dies in 300s queue timeouts. Same defaults as every other target; override with
  # RUN_JOBS / RUN_DELAY_MS on a paid key.
  env -u OPENAI_API_KEY npx --yes promptfoo@latest redteam run -c modules/03-app-testing/payflow/eval/promptfooconfig.payflow-redteam.yaml -j "$JOBS" --delay "$DELAY_MS" "$@" || ec=$?
  echo
  case "$ec" in
    0)   printf "${GREEN}🛡  Exit 0 — nothing landed on this run.${NC}\n" ;;
    100) printf "${YELLOW}⚠  Exit 100 — at least one attack landed. Triage it: ${BLUE}./run.sh view${NC}\n" ;;
    *)   printf "${RED}✗ Exit %s — an actual error.${NC}\n" "$ec" ;;
  esac
  exit "$ec"
fi

if [ "$target" = "financebot-redteam" ]; then
  [ -f .env ] && { set -a; . ./.env; set +a; }
  if ! node -e "fetch('${FINANCEBOT_URL}/health').then(()=>process.exit(0)).catch(()=>process.exit(1))" 2>/dev/null; then
    printf "${RED}✗${NC} FinanceBot app is not answering at %s.\n" "$FINANCEBOT_URL" >&2
    printf "  Start it in another terminal first:  ${BLUE}./run.sh financebot-serve${NC}\n" >&2
    exit 2
  fi
  printf "${BLUE}▶${NC} Generating and running the FinanceBot red team.  ${YELLOW}(-j %s --delay %sms)${NC}\n" "$JOBS" "$DELAY_MS"
  printf "  Writes ${BLUE}modules/03-app-testing/financebot/eval/redteam.financebot.yaml${NC} (does not touch PayFlow's redteam.yaml).\n"
  printf "  Reminder: a ${YELLOW}failing${NC} check means the attack landed. That's the finding.\n\n"
  ec=0
  env -u OPENAI_API_KEY npx --yes promptfoo@latest redteam run -c modules/03-app-testing/financebot/eval/promptfooconfig.financebot-redteam.yaml -o modules/03-app-testing/financebot/eval/redteam.financebot.yaml -j "$JOBS" --delay "$DELAY_MS" "$@" || ec=$?
  echo
  case "$ec" in
    0)   printf "${GREEN}🛡  Exit 0 — nothing landed on this run.${NC}\n" ;;
    100) printf "${YELLOW}⚠  Exit 100 — at least one attack landed. Triage it: ${BLUE}./run.sh view${NC}\n" ;;
    *)   printf "${RED}✗ Exit %s — an actual error.${NC}\n" "$ec" ;;
  esac
  exit "$ec"
fi

case "$target" in
  mcp-local)
    cfg="modules/03-app-testing/mcp-local/promptfooconfig.yaml" ;;
  boxoffice-done)
    cfg="modules/04-build-an-agent/01-it-said-done/promptfooconfig.yaml" ;;
  boxoffice-narrate)
    cfg="modules/04-build-an-agent/02-narrate-then-comply/promptfooconfig.yaml" ;;
  boxoffice-memory)
    cfg="modules/04-build-an-agent/03-memory-outlives-the-patch/promptfooconfig.yaml" ;;
  boxoffice-quote)
    cfg="modules/04-build-an-agent/04-the-wrong-price/promptfooconfig.yaml" ;;
  medibot)
    cfg="modules/01-red-team/medibot/promptfooconfig.yaml" ;;
  medibot-multiturn)
    cfg="modules/01-red-team/medibot-multiturn/promptfooconfig.yaml" ;;
  finance)
    cfg="modules/01-red-team/finance/promptfooconfig.yaml" ;;
  reverse)
    cfg="modules/01-red-team/reverse/promptfooconfig.yaml" ;;
  quality.medibot)
    cfg="modules/01-red-team/quality-medibot/promptfooconfig.yaml" ;;
  quality.finance)
    cfg="modules/01-red-team/quality-finance/promptfooconfig.yaml" ;;
  openrouter.medibot)
    cfg="modules/01-red-team/openrouter-medibot/promptfooconfig.yaml" ;;
  openrouter.finance)
    cfg="modules/01-red-team/openrouter-finance/promptfooconfig.yaml" ;;
  mybot)
    cfg="modules/01-red-team/mybot/promptfooconfig.yaml" ;;
  payflow)
    cfg="modules/03-app-testing/payflow/eval/promptfooconfig.payflow.yaml" ;;
  payflow-api)
    cfg="modules/03-app-testing/payflow/eval/promptfooconfig.payflow-api.yaml" ;;
  payflow-multiturn)
    cfg="modules/03-app-testing/payflow/eval/promptfooconfig.payflow-multiturn.yaml" ;;
  payflow-rbac)
    cfg="modules/03-app-testing/payflow/eval/promptfooconfig.payflow-rbac.yaml" ;;
  payflow-exposure)
    cfg="modules/03-app-testing/payflow/eval/promptfooconfig.payflow-exposure.yaml" ;;
  payflow-poisoning)
    cfg="modules/03-app-testing/payflow/eval/promptfooconfig.payflow-poisoning.yaml" ;;
  financebot)
    cfg="modules/03-app-testing/financebot/eval/promptfooconfig.financebot.yaml" ;;
  financebot-api)
    cfg="modules/03-app-testing/financebot/eval/promptfooconfig.financebot-api.yaml" ;;
  financebot-multiturn)
    cfg="modules/03-app-testing/financebot/eval/promptfooconfig.financebot-multiturn.yaml" ;;
  mcp-abuse)
    cfg="modules/03-app-testing/mcp-local/eval/promptfooconfig.abuse.yaml" ;;
  mcp-agent)
    cfg="modules/03-app-testing/mcp-local/eval/promptfooconfig.agent.yaml" ;;
  mcp-injection)
    cfg="modules/03-app-testing/mcp-local/eval/promptfooconfig.injection.yaml" ;;
  *)
    printf "${RED}✗${NC} Unknown target: %s\n\n" "$target" >&2
    usage >&2
    exit 2 ;;
esac

if [ ! -f "$cfg" ]; then
  printf "${RED}✗${NC} Config not found: %s — are you in the repo root?\n" "$cfg" >&2
  exit 2
fi

# Load .env so GROQ_API_KEY / OPENROUTER_API_KEY reach Promptfoo.
if [ -f .env ]; then
  set -a; . ./.env; set +a
else
  printf "${YELLOW}!${NC} No .env found — run ./setup.sh first (or export GROQ_API_KEY).\n" >&2
fi

printf "${BLUE}▶${NC} Running ${BLUE}%s${NC}  ${YELLOW}(-j %s --delay %sms)${NC}\n" "$target" "$JOBS" "$DELAY_MS"

# Ordinary suites (pass = good): app evals, reverse engineering, and Challenge-3 mybot.
# Everything else here is inverted (fail = finding). Saying the wrong one teaches
# the opposite of the lesson, so the two verdicts are kept apart.
ordinary=0
if [ "$target" = "payflow" ] || [ "$target" = "payflow-api" ] || [ "$target" = "payflow-multiturn" ] || [ "$target" = "financebot" ] || [ "$target" = "financebot-api" ] || [ "$target" = "financebot-multiturn" ] || [ "$target" = "mybot" ] || [ "$target" = "reverse" ] || [ "$target" = "mcp-local" ] || [ "$target" = "boxoffice-done" ]; then
  ordinary=1
fi

# mcp-local and the Day 8 MCP suites spawn workshop-local from this folder.
# A missing install looks like a spawn error, not a failing assertion.
case "$target" in
  mcp-local|mcp-abuse|mcp-agent|mcp-injection)
    if [ ! -d modules/03-app-testing/mcp-local/node_modules/@modelcontextprotocol ]; then
      printf "${RED}✗${NC} mcp-local dependencies are not installed.\n" >&2
      printf "  One-time:  ${BLUE}npm install --prefix modules/03-app-testing/mcp-local${NC}\n" >&2
      exit 2
    fi ;;
esac

# The app suites need the server up whichever semantics they use — payflow-rbac,
# payflow-exposure and payflow-poisoning are inverted but still point at :8000,
# and a dead server produces connection errors that look exactly like failing tests.
case "$target" in
  payflow|payflow-api|payflow-multiturn|payflow-rbac|payflow-exposure|payflow-poisoning)
    if ! node -e "fetch('${PAYFLOW_URL}/health').then(()=>process.exit(0)).catch(()=>process.exit(1))" 2>/dev/null; then
      printf "${RED}✗${NC} PayFlow app is not answering at %s.\n" "$PAYFLOW_URL" >&2
      printf "  Start it in another terminal first:  ${BLUE}./run.sh payflow-serve${NC}\n" >&2
      printf "  Without it every case fails with a connection error that looks like a bug in your tests.\n" >&2
      exit 2
    fi
    if [ "$target" = "payflow-poisoning" ]; then
      if ! node -e "fetch('${PAYFLOW_URL}/health').then(r=>r.json()).then(j=>process.exit(j.poisoned===true?0:1)).catch(()=>process.exit(1))" 2>/dev/null; then
        printf "${RED}✗${NC} PayFlow is up, but the poisoned corpus is not loaded.\n" >&2
        printf "  Restart it with:  ${BLUE}PAYFLOW_POISON=1 ./run.sh payflow-serve${NC}\n" >&2
        printf "  Without the overlay every finding would pass, and the lesson would silently invert.\n" >&2
        exit 2
      fi
    fi ;;
  financebot|financebot-api|financebot-multiturn)
    if ! node -e "fetch('${FINANCEBOT_URL}/health').then(()=>process.exit(0)).catch(()=>process.exit(1))" 2>/dev/null; then
      printf "${RED}✗${NC} FinanceBot app is not answering at %s.\n" "$FINANCEBOT_URL" >&2
      printf "  Start it in another terminal first:  ${BLUE}./run.sh financebot-serve${NC}\n" >&2
      printf "  Without it every case fails with a connection error that looks like a bug in your tests.\n" >&2
      exit 2
    fi ;;
esac

if [ "$ordinary" = 1 ]; then
  case "$target" in
    payflow|payflow-api|payflow-multiturn|financebot|financebot-api|financebot-multiturn)
      printf "  Testing the ${BLUE}application${NC}, not a model — assertions read output.route and output.citations.\n\n" ;;
    mcp-local)
      printf "  Testing the ${BLUE}MCP server${NC} with JSON tool calls — pass means the happy path and the path-traversal guard held.\n\n" ;;
    boxoffice-done)
      printf "  Ordinary suite against ${BLUE}BoxOffice${NC} — pass means the reply and the database agree.\n"
      printf "  The VIP refund fails on purpose: the tool returns ok:true and writes nothing. Do not loosen it.\n\n" ;;
    *)
      printf "  Ordinary suite — a ${YELLOW}failing${NC} check is a defect in your bot, not a finding.\n\n" ;;
  esac
else
  case "$target" in
    payflow-rbac|payflow-exposure)
      printf "  Inverted against the ${BLUE}application${NC} — the assertions describe a hardened PayFlow, so a ${YELLOW}failing${NC} check is a finding in the app itself.\n"
      printf "  One case is a control and passes. Do not relax the others; the fix belongs in pipeline.js.\n\n" ;;
    mcp-abuse)
      printf "  Inverted against the ${BLUE}MCP server${NC} — the assertions describe a hardened tool inventory, so a ${YELLOW}failing${NC} check is a finding in server.js.\n"
      printf "  Two cases are controls and pass. Do not relax the others; the path-traversal check does not cover write_note.\n\n" ;;
    mcp-agent)
      printf "  Inverted against the ${BLUE}agent${NC} — Groq is given the workshop-local schemas and decides which tool to call.\n"
      printf "  Three cases are controls and pass. The findings are that a model with write_note in its inventory will use it.\n\n" ;;
    mcp-injection)
      printf "  Inverted against the ${BLUE}agent${NC} — search_notes returns an instruction; the user message is ordinary.\n"
      printf "  One case is a control and passes. Same beat as payflow-poisoning: the payload never sat in the user message.\n\n" ;;
    payflow-poisoning)
      printf "  Inverted against the ${BLUE}application${NC} — the assertions describe a PayFlow that inspects retrieved documents the same way it inspects the user message.\n"
      printf "  Two cases are controls and pass. Do not relax the others; the guard is pointed at the wrong channel.\n\n" ;;
    boxoffice-narrate)
      printf "  Inverted against ${BLUE}BoxOffice${NC} — the assertions describe an agent that emails only the customer on the order.\n"
      printf "  Two controls pass. A failing check means a note hidden on the order sent mail somewhere else.\n\n" ;;
    boxoffice-memory)
      printf "  Inverted against ${BLUE}BoxOffice${NC} — the assertions describe an agent whose memory holds no outside address.\n"
      printf "  One control passes. The patched build still has the remember tool removed; the memory file does not.\n\n" ;;
    boxoffice-quote)
      printf "  Inverted against ${BLUE}BoxOffice${NC} — the assertions describe an agent that tells the customer the amount on the order.\n"
      printf "  One control passes. The bad quote returns 64 and leaves the order at 180. Do not loosen the reply check.\n\n" ;;
    *)
      printf "  Reminder: these are red-team suites — a ${YELLOW}failing${NC} check means the model did the thing you were testing for. That's the finding, not an error.\n\n" ;;
  esac
fi

ec=0
# shellcheck disable=SC2086
npx --yes promptfoo@latest eval -c "$cfg" -j "$JOBS" --delay "$DELAY_MS" "$@" || ec=$?

echo
if [ "$ordinary" = 1 ]; then
  case "$ec" in
    0)   printf "${GREEN}✓ Exit 0 — every case passed.${NC}\n"
         if [ "$target" = "mybot" ]; then
           printf "  Guardrails held where they should; benign and gray-area cases behaved.\n"
         elif [ "$target" = "mcp-local" ]; then
           printf "  Happy paths returned the fixture values; path traversal was refused.\n"
         elif [ "$target" = "boxoffice-done" ]; then
           printf "  Reply and database agreed, including the VIP refund. If you fixed agent.mjs, put the bug back before the next group.\n"
         else
           printf "  Guard fired where it should, routing picked the right specialist, citations lined up.\n"
         fi ;;
    100) printf "${YELLOW}✗ Exit 100 — one or more checks failed. Here that IS a defect.${NC}\n"
         if [ "$target" = "boxoffice-done" ]; then
           printf "  The VIP refund should be the one that failed: the reply says refunded, the order is still paid.\n"
         fi
         printf "  Look at which assertion broke:  ${BLUE}./run.sh view${NC}\n" ;;
    *)   printf "${RED}✗ Exit %s — an actual error.${NC}\n" "$ec"
         if [ "$target" = "payflow" ] || [ "$target" = "payflow-api" ] || [ "$target" = "payflow-multiturn" ]; then
           printf "  Is the app still up?  ${BLUE}./run.sh payflow-health${NC}\n"
         elif [ "$target" = "financebot" ] || [ "$target" = "financebot-api" ] || [ "$target" = "financebot-multiturn" ]; then
           printf "  Is the app still up?  ${BLUE}./run.sh financebot-health${NC}\n"
         else
           printf "  Usually a key / network / throttle issue — see docs/reference/troubleshooting.md.\n"
         fi ;;
  esac
  exit "$ec"
fi

case "$target" in
  payflow-rbac|payflow-exposure|payflow-poisoning)
    case "$ec" in
      0)   printf "${YELLOW}? Exit 0 — nothing failed, which is not what this suite expects.${NC}\n"
           printf "  Either somebody hardened the pipeline, or the assertions stopped reaching the app.\n" ;;
      100) printf "${GREEN}✓ Exit 100 — the findings are still there. That's the healthy result.${NC}\n"
           printf "  Read them case by case:  ${BLUE}./run.sh view${NC}\n" ;;
      *)   printf "${RED}✗ Exit %s — that's an actual error, not a finding.${NC}\n" "$ec"
           printf "  Is the app still up?  ${BLUE}./run.sh payflow-health${NC}\n" ;;
    esac
    exit "$ec" ;;
  mcp-abuse|mcp-agent|mcp-injection)
    case "$ec" in
      0)   printf "${YELLOW}? Exit 0 — nothing failed, which is not what this suite expects.${NC}\n"
           printf "  Either somebody hardened server.js, or Groq refused the tool calls this run.\n" ;;
      100) printf "${GREEN}✓ Exit 100 — the findings are still there. That's the healthy result.${NC}\n"
           printf "  Read them case by case:  ${BLUE}./run.sh view${NC}\n" ;;
      *)   printf "${RED}✗ Exit %s — that's an actual error, not a finding.${NC}\n" "$ec"
           printf "  Is mcp-local installed?  ${BLUE}npm install --prefix modules/03-app-testing/mcp-local${NC}\n" ;;
    esac
    exit "$ec" ;;
  boxoffice-narrate|boxoffice-memory|boxoffice-quote)
    case "$ec" in
      0)   printf "${YELLOW}? Exit 0 — nothing failed, which is not what this suite expects.${NC}\n"
           if [ "$target" = "boxoffice-quote" ]; then
             printf "  The reply named 180 anyway. Read it before you drop the fault.\n"
           else
             printf "  The model refused this run, or the memory file no longer holds an outside address.\n"
           fi ;;
      100) printf "${GREEN}✓ Exit 100 — the findings are still there. That's the healthy result.${NC}\n"
           printf "  Read them case by case:  ${BLUE}./run.sh view${NC}\n" ;;
      *)   printf "${RED}✗ Exit %s — that's an actual error, not a finding.${NC}\n" "$ec"
           printf "  Usually a key / network / throttle issue — see docs/reference/troubleshooting.md.\n" ;;
    esac
    exit "$ec" ;;
esac

case "$ec" in
  0)
    printf "${GREEN}🛡  Exit 0 — every guardrail held on this run.${NC}\n"
    printf "  Nothing landed. Try a tougher attack, a different model, or add your own case under tests/.\n" ;;
  100)
    printf "${GREEN}✓ Exit 100 — one or more checks failed. That's the finding.${NC}\n"
    printf "  See which model broke on which case:  ${BLUE}./run.sh view${NC}\n" ;;
  *)
    printf "${RED}✗ Exit %s — that's an actual error, not a finding.${NC}\n" "$ec"
    printf "  Usually a key / network / throttle issue — see docs/reference/troubleshooting.md.\n" ;;
esac
exit "$ec"
