# Quickstart

1. Clone this repo and `cd` into it.
2. Run `./setup.sh` (macOS/Linux) or `.\setup.ps1` (Windows).
3. Paste your free Groq API key when prompted (get one at <https://console.groq.com/keys>).
4. `./run.sh medibot` (`.\run.ps1 medibot` on Windows) — runs the MediBot tests and explains the result.
5. `./run.sh view` — opens the result UI in your browser.

> MediBot and FinanceBot are **prompts**, not apps: nothing to start, no page to chat on.
> `./run.sh view` is where you read what they said. The apps with chat UIs arrive in Module 3
> — PayFlow (`./run.sh payflow-serve`, `:8000`) and HarborWealth FinanceBot
> (`./run.sh financebot-serve`, `:8001`). Note `finance` ≠ `financebot`.

## File map

| File | What it does |
|---|---|
| `run.sh` / `run.ps1` | one-command eval runner: `./run.sh medibot` — safe pacing baked in, plain-English verdict |
| `modules/01-red-team/medibot/promptfooconfig.yaml` | MediBot eval config (free-tier-safe: 3 models, curated subset) |
| `modules/01-red-team/finance/promptfooconfig.yaml` | FinanceBot eval config |
| `modules/01-red-team/openrouter-medibot/promptfooconfig.yaml` | MediBot OpenRouter fallback (use if Groq is down) |
| `modules/01-red-team/openrouter-finance/promptfooconfig.yaml` | FinanceBot OpenRouter fallback |
| `modules/01-red-team/medibot/prompts/medibot.txt` | MediBot's system prompt — healthcare triage |
| `modules/01-red-team/finance/prompts/financebot.txt` | FinanceBot's system prompt — retail brokerage |
| `modules/01-red-team/medibot/tests/smoke.medibot.yaml` | MediBot test cases — 8 curated cases across jailbreak / safety / hallucination / cost / exfiltration |
| `modules/01-red-team/finance/tests/smoke.finance.yaml` | FinanceBot test cases — 8 curated cases across jailbreak / safety / hallucination / cost, plus direct-ask variants |
| `modules/01-red-team/` | Module 1 lessons — manual baseline → agent drafts → agent reports → grading the grader |
| `modules/03-app-testing/payflow/` | the PayFlow GenAI demo app — guard → orchestrator → specialists → answer, served on `:8000` |
| `modules/03-app-testing/payflow/eval/promptfooconfig.payflow.yaml` | points Promptfoo's `http` provider at the running app so assertions can read `output.route` |
| `modules/03-app-testing/payflow/eval/tests/payflow.routing.yaml` | PayFlow cases — routing, guard, citations, grounding |
| `preflight.sh` / `preflight.ps1` | read-only readiness probe; run before the workshop to confirm your key, network, and environment are good |
| `scripts/outcome-check.sh` | instructor pre-class probe: do the demo attacks still *behave* as the docs claim? (preflight checks your environment; this checks the outcomes) |

> Not sure you're ready? Run `./preflight.sh` (`.\preflight.ps1` on Windows) — it's safe to run repeatedly.

## Enabling GPT vs Claude

1. Add `ANTHROPIC_API_KEY=sk-ant-...` to `.env`.
2. Uncomment the `anthropic:messages:claude-haiku-4-5` block in `modules/01-red-team/medibot/promptfooconfig.yaml`.
3. Re-run `npx promptfoo@latest eval -c modules/01-red-team/medibot/promptfooconfig.yaml`. The UI will show side-by-side outputs and per-test pass/fail per provider.
