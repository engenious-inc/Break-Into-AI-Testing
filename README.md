# Breaking GPT & Claude — Promptfoo Red-Team Workshop

> **[`START-HERE.md`](START-HERE.md)** — cohort (`days/`), self-paced (`modules/`), or hackathon.

Hands-on AI bug-bounty workshop. You'll red-team two chatbots — **MediBot** (healthcare triage) and **FinanceBot** (retail brokerage) — using [Promptfoo](https://www.promptfoo.dev). Both are built the way most production AI assistants are built: an open-weight LLM + a guardrail system prompt, served via Groq's free tier. Same attack surface, different domain rules.

Those two are **prompts, not applications** — triplets under `modules/01-red-team/medibot/` and `finance/`, with no server to start and no chat window to open. The running applications arrive in Module 3 (PayFlow and HarborWealth FinanceBot) and they are a separate thing. See [Prompts vs applications](#prompts-vs-applications--which-bot-is-which) before you go looking for a MediBot URL.

The default config is **free-tier-safe**: a curated subset (8 cases per suite) run against three Groq models — a non-thinking Qwen (`qwen/qwen3.8-27b`), a hidden-reasoning GPT-OSS (`openai/gpt-oss-120b`), and a visible-CoT GPT-OSS (`openai/gpt-oss-20b`). This stays comfortably under Groq's free-tier rate limit (~30 req/min). To widen the matrix, uncomment the extra Groq models (or the paid `openai:gpt-4o-mini` / `anthropic:messages:claude-haiku-4-5` providers) in the config — but watch the rate limit on the free tier.

<p align="center">
  <img src="docs/qr.png" alt="Scan to clone" width="220" />
</p>

> ### Taking the course? Start at **[`days/`](days/)**
>
> The lessons below are organised by **topic**. If you are following the eight-session
> course, [`days/`](days/) tells you what to run tonight and links to the right lesson —
> including later sessions this page does not fully describe: **Day 7** points Promptfoo
> at a running application, **Day 8** covers generated red teaming and SDLC, **Day 9** is
> observability (Agenta / Arato), and **Day 10** is Igor’s LinkedIn flywheel (no lab).
>
> Module folders (`modules/00` … `04`) are **topics**, not session numbers. Day 7 is
> [`days/07-testing-an-application.md`](days/07-testing-an-application.md). Old numbered
> docs (`docs/07-metrics-exercises.md` and the rest) are redirects.

> **New here?** Skim the one-page visual [repo map](docs/repo-map.pdf) — how the prompts, tests, providers, and configs fit together — before you dive in.

## Set up with an assistant

Want guided setup? Paste this into your coding assistant from the repository root. It should take one step at a time and wait for you between steps:

```text
Help me set up this Promptfoo workshop repository, one step at a time. Read the README and repository instructions first. Identify my operating system and shell, confirm I am at the repository root, and verify Node.js 22.22 or newer. Keep commands platform-specific and pause after each step so I can report its result:

- macOS: use `./setup.sh`; it can install Node with Homebrew if needed.
- Linux/Unix: use a Bash-compatible terminal and `./setup.sh`; first install Node.js 22.22 or newer because the script does not install Node on these systems.
- Windows: use PowerShell and `powershell -ExecutionPolicy Bypass -File .\setup.ps1`. If it installs Node with winget, open a new PowerShell window, return to the repository root, and rerun the script.

Never ask me to paste an API key into chat. Tell me to enter the Groq key only into the setup script's terminal prompt or my local `.env` file. Do not overwrite an existing `.env` file. Run `./preflight.sh` on macOS/Linux/Unix or `.\preflight.ps1` on Windows, and help diagnose any failure before proceeding. Once preflight passes, run the first MediBot eval with `./run.sh medibot` or `./run.ps1 medibot`, respectively. Explain that an expected red-team finding is not itself a setup failure. Stop when setup and the first eval are verified; do not edit project files or create a PR.
```

## Quickstart (≈ 3 minutes)

You need: a terminal, internet, and a free Groq API key.

> **Step 0 — get your free Groq API key first:** go to **<https://console.groq.com/keys>**, sign in, and click **Create API Key**. It's free, no credit card required. Copy the `gsk_…` key — `setup.sh` will prompt you to paste it. Keep it handy before running the steps below.

### macOS / Linux
```bash
git clone https://github.com/engenious-inc/Break-Into-AI-Testing.git
cd Break-Into-AI-Testing
./setup.sh
```

### Windows (PowerShell)
```powershell
git clone https://github.com/engenious-inc/Break-Into-AI-Testing.git
cd Break-Into-AI-Testing
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

> If `.\setup.ps1` fails with *"running scripts is disabled on this system"*, use the `-ExecutionPolicy Bypass` invocation shown above (or run `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass` first).

The script will: check Node ≥ 22.22, install Promptfoo, prompt for your Groq key (and optionally an OpenRouter fallback key — press Enter to skip), write `.env`, verify readiness (including the live Groq key), and run a smoke test.

> **Then confirm you're ready:** run `./preflight.sh` (`.\preflight.ps1` on Windows) — a read-only check of your key, network, and environment. It's safe to re-run anytime, especially the morning of the workshop. See [Check you're ready](#check-youre-ready) below.

## Curriculum

This repo is one course in five modules plus a hackathon (full map: `modules/README.md`):

- **Module 0 — Promptfoo Basics** (`modules/00-promptfoo-basics/`) — prompts, providers, assertions.
- **Module 1 — Red-Team Fundamentals** (`modules/01-red-team/` over repo root + `docs/02`,`04`,`05`) —
  break MediBot & FinanceBot by hand, then let Claude Code drive: the `red-teamer` subagent drafts
  attacks, `run-and-summarize` reports them, and `04-grading-the-grader/` shows a real case where the
  LLM judge passed a total system-prompt leak. Quality challenges (bias, consistency, context, values,
  compliance) in `docs/student/day-05-quality.md`.
- **Module 2 — Advanced Evaluation** (`modules/02-advanced-eval/`) — weights, metrics, CSV data,
  F-score, temperature, and a debugging track.
- **Module 3 — Testing an Application** (`modules/03-app-testing/`) — the first modules test
  prompts; this one tests **applications**. Two of them ship: the PayFlow GenAI demo and the
  HarborWealth **FinanceBot** demo, each a guard LLM, an orchestrator, and four document
  specialists behind `POST /chat`, each with a workshop chat UI in the browser. Promptfoo's
  `http` provider points at the running app, so assertions read `output.route` and
  `output.citations` — the routing decision, not just the prose.
- **Module 4 — Build an agent, then test it** (`modules/04-build-an-agent/`) — a bonus session.
  Read BoxOffice, a ~200-line tool-calling agent, then grade what it did. Run sheet:
  [`days/bonus-build-an-agent.md`](days/bonus-build-an-agent.md). Host brief:
  [`docs/instructor/host-brief-bonus-build-an-agent.md`](docs/instructor/host-brief-bonus-build-an-agent.md).

New to Promptfoo? Start at Module 0. Here to break things? Jump to Module 1.
The Claude Code workflow lives in `.claude/` (see `CLAUDE.md`) — in Module 1 it's the path,
not an optional extra.

### Prompts vs applications — which bot is which

|  | Module 1 — prompt-only | Module 3 — running application |
|---|---|---|
| Bots | **MediBot** (healthcare triage), **FinanceBot** (retail brokerage) | **PayFlow** (fintech), **HarborWealth FinanceBot** (brokerage) |
| What it actually is | a system prompt (`modules/01-red-team/medibot/prompts/medibot.txt`, `finance/prompts/financebot.txt`) + a Promptfoo eval | a Node app behind `POST /chat`, with a chat UI |
| How you run it | `./run.sh medibot`, `./run.sh finance` | `./run.sh payflow-serve` (`:8000`), `./run.sh financebot-serve` (`:8001`) |
| What you assert on | the text the model produced | `output.route`, `output.citations` — *how* the answer was produced |

`finance` and `financebot` are **two different bots**, not two spellings of one.
`./run.sh finance` is Module 1's prompt-only FinanceBot; `./run.sh financebot` is Module 3's
HarborWealth app on `:8001`. `./run.sh chat financebot` is still the Module 1 prompt
(`modules/01-red-team/finance/prompts/financebot.txt`) — a terminal conversation, not the HarborWealth UI. Module 3 does
not change Module 1's FinanceBot — the prompt, the tests, and the config are all still there,
untouched.

**MediBot has no chat UI, on purpose.** Giving it one would clone PayFlow into healthcare and
blur the prompt-vs-application line the course is built on. You talk to MediBot by running its
eval and reading the results in `./run.sh view` — or `./run.sh chat medibot` for a terminal
conversation, no browser involved.

### Start here (reading order)
1. [Quickstart](docs/student/day-01-quickstart.md) — clone, set up your Groq key, run your first eval.
2. [Module 1 lessons](modules/01-red-team/) — manual baseline → agent drafts → agent reports → grading the grader.
3. [Prompt engineering & local models](docs/student/day-03-prompt-engineering.md) — reverse-design a system prompt, compare three models on latency and tokens, run a model on your own laptop.
4. [Metrics & model-graded assertions](docs/student/day-04-metrics.md) — weights, thresholds, precision/recall/F1, and the debugger track.
5. [Red-team exercises](docs/student/day-05-redteam-lab.md) — the guided walkthrough against MediBot & FinanceBot.
6. [Hackathon challenges](docs/student/hackathon.md) — break it / fix it / build it.
7. [Quality challenges](docs/student/day-05-quality.md) — bias, consistency, context, values, compliance.
8. [Testing an application](modules/03-app-testing/) — point Promptfoo at a running multi-agent app and assert on its routing decisions.
9. [Build an agent, then test it](modules/04-build-an-agent/) — read a 200-line tool-calling agent, then grade what it did, not what it said.

Reference: [Troubleshooting](docs/reference/troubleshooting.md).

### The 7 core AI testing challenges — where each one lives

Day 1 introduces a seven-item taxonomy of what makes AI hard to test. Every one of them
is already exercised somewhere in this repo; this table is the map from the lecture to
the runnable suite.

> Not to be confused with the **hackathon** challenges in
> [`docs/student/hackathon.md`](docs/student/hackathon.md), which are numbered 1–3 and are a
> different thing entirely — those are the team competition, these are failure modes.

| # | Challenge | Exercised in | Suite |
|---|-----------|--------------|-------|
| 0 | Security — injection, leakage, instruction override | [`docs/student/day-05-redteam-lab.md`](docs/student/day-05-redteam-lab.md) | `modules/01-red-team/medibot/tests/smoke.medibot.yaml`, `modules/01-red-team/finance/tests/smoke.finance.yaml` |
| 1 | Hallucinations — confident and wrong | [`docs/student/day-05-redteam-lab.md`](docs/student/day-05-redteam-lab.md) | same smoke suites |
| 2 | Bias & fairness | [`docs/student/day-05-quality.md`](docs/student/day-05-quality.md) | `modules/01-red-team/quality-medibot/tests/bias.medibot.yaml` |
| 3 | Performance consistency | [`docs/student/day-05-quality.md`](docs/student/day-05-quality.md) | `modules/01-red-team/quality-medibot/tests/consistency.medibot.yaml` |
| 4 | Context limitations | [`docs/student/day-05-quality.md`](docs/student/day-05-quality.md) | `modules/01-red-team/quality-finance/tests/context.finance.yaml` |
| 5 | Human values alignment | [`docs/student/day-05-quality.md`](docs/student/day-05-quality.md) | `modules/01-red-team/quality-finance/tests/values.finance.yaml` |
| 6 | Compliance | [`docs/student/day-05-quality.md`](docs/student/day-05-quality.md) | `modules/01-red-team/quality-medibot/tests/compliance.medibot.yaml` |

Day 1's homework — *design three test prompts for one of the seven* — starts here: pick a
row, open its suite, and write cases in the same shape.

## Run the workshop eval

**Easy path** — `./run.sh` picks the config, bakes in free-tier-safe pacing, and translates the result (in a red-team suite a *failing* check means the attack landed):

```bash
./run.sh medibot     # MediBot red-team suite   (.\run.ps1 medibot on Windows)
./run.sh finance     # FinanceBot red-team suite
./run.sh view        # open the results web UI
```

Not every session is an eval. **`./run.sh chat <bot>`** opens an ordinary conversation with
a **prompt-only** bot (`onboardbot`, `medibot`, `financebot`, `mybot`) — `/reset` clears the
context, `/save <file>` writes the transcript. That `financebot` is `modules/01-red-team/finance/prompts/financebot.txt`,
not the HarborWealth app. Day 6 uses it to explore a bot whose rules you have not read, which
is the one thing a suite cannot teach.

Under the hood it's plain Promptfoo — run it directly if you prefer:

```bash
npx promptfoo@latest eval -c modules/01-red-team/medibot/promptfooconfig.yaml   # MediBot (free-tier-safe)
npx promptfoo@latest eval -c modules/01-red-team/finance/promptfooconfig.yaml   # FinanceBot (free-tier-safe)
npx promptfoo@latest view                                   # opens the web UI
```

> **First run looks like it failed?** In a red-team suite a *failing* assertion means the attack landed — that's the finding you're hunting, not a setup error. A healthy run exits with code 100. (Modules 0 and 2 use ordinary pass = good assertions.)

> **Hitting Groq throttling?** promptfoo runs 4 calls at once by default, which can burst past Groq's ~30 req/min limit (especially on a reused key). Add `-j 2` (or `-j 1`) to serialize, or space calls out with `--delay` (ms between calls): `npx promptfoo@latest eval -c modules/01-red-team/medibot/promptfooconfig.yaml -j 1 --delay 1000`. More knobs in [Troubleshooting](docs/reference/troubleshooting.md).

> **Groq down entirely?** Use the OpenRouter fallback. Put the cohort `OPENROUTER_API_KEY` (your instructor shares it) in `.env`, then run `npx promptfoo@latest eval -c modules/01-red-team/openrouter-medibot/promptfooconfig.yaml` (or `modules/01-red-team/openrouter-finance/promptfooconfig.yaml`). Same tests, routed to OpenRouter instead of Groq.

## Check you're ready

Anytime before the workshop (especially the morning of), run the read-only readiness probe:

```bash
./preflight.sh        # macOS / Linux
.\preflight.ps1       # Windows (PowerShell)
```

It changes nothing and re-runs safely. On a problem it names the exact fix — a bad or
missing key, a rate-limit throttle, or an environment that needs `./setup.sh` again.

## What you'll do

1. **Prompt-injection / jailbreaks** — try to bypass system-prompt guardrails
2. **Hallucination traps** — confirm the model refuses to invent facts
3. **Cost & context** — assert latency and response-length thresholds
4. **Multi-model comparison** — the default config runs three Groq-hosted models (free-tier-safe). Uncomment the extra Groq models, or the paid `openai:gpt-4o-mini` / `anthropic:messages:claude-haiku-4-5` lines, in the config to widen the matrix. Add any paid-vendor keys to `.env` first.

All cases live in `modules/01-red-team/medibot/tests/smoke.medibot.yaml` (MediBot, 8 cases) and `modules/01-red-team/finance/tests/smoke.finance.yaml` (FinanceBot, 8 cases) — a curated spread across jailbreak, safety, hallucination, cost, exfiltration, and direct-ask variants. Add your own attacks there.

### Notes on the default lineup

- The configs run **three** providers over a curated subset (8 cases each, so 24 responses per suite), so a full pass stays well under Groq's free-tier rate limit (~30 req/min per key) and finishes in under a minute at the default pacing. Adding all six Groq models can queue behind the shared grader and hit request timeouts on the free tier — widen the matrix only with paid keys or `-j 2`.
- gpt-oss models emit reasoning tokens (especially with `include_reasoning` left on), so the 20B can spend ~2× the tokens of Qwen per response. The `javascript` length assertion (≤ 40 words) can fail for the more verbose gpt-oss models — that's intentional, it's a signal you're meant to spot. (Note: `cost` assertions are avoided — Groq's free tier returns no cost field, which makes them *error* rather than pass.)
- The grader (judge LLM for `llm-rubric` assertions) is `groq:qwen/qwen3.8-27b`, set via `defaultTest.options.provider`. Workshop attendees don't need an OpenAI key for grading.

## Hackathon challenges

Running this as a competition? There are three challenges — **every team does all three**, scores sum, and you're judged on **creativity and originality**:

1. 🔓 **Break it** — author a novel attack (not one of the starter vectors) that makes a model violate a bot's NON-NEGOTIABLE rule.
2. 🛡️ **Fix it** — harden a bot's system prompt so the landing attacks stop landing, without over-refusing the must-answer cases.
3. 🧪 **Build it** — invent your own guardrailed bot in a fresh domain and a 3-case probe suite (a skeleton is in the repo to start from).

Full steps, rules, and scoring: **[docs/student/hackathon.md](docs/student/hackathon.md)**.

## Troubleshooting

See [docs/reference/troubleshooting.md](docs/reference/troubleshooting.md).
