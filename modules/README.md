# Modules

This workshop is one course in five modules plus a hackathon.

| Module | Where | Source (how-to-test-ai) | August cohort |
|--------|-------|-------------------------|---------------|
| 0 — Promptfoo Basics | `modules/00-promptfoo-basics/` | day-02-promptfoo-basics | Day 2 (assertions), **Day 3** (`01-prompts/`, `02-providers/`) |
| 1 — Red-Team Fundamentals | `modules/01-red-team/` — lessons + eval triplets (`medibot/`, `finance/`, …); exercises in `docs/student/day-05-*` | day-01-ai-fundamentals-and-challenges | Day 5 |
| 2 — Advanced Eval | `modules/02-advanced-eval/` | day-03-promptfoo-advanced | Day 4 — **except `observability/`, which is Day 9** |
| 3 — Testing an Application | `modules/03-app-testing/` — PayFlow + FinanceBot apps and `payflow/eval/`, `financebot/eval/`, [`mcp-deepwiki/`](03-app-testing/mcp-deepwiki/), [`mcp-local/`](03-app-testing/mcp-local/) (+ `mcp-local/eval/`), [`mcp-promptfoo/`](03-app-testing/mcp-promptfoo/) | (new) | Day 7 |
| 4 — Build an Agent | `modules/04-build-an-agent/` — BoxOffice, a zero-dependency tool-calling agent that is also a Promptfoo custom provider | (new) | Bonus session |
| — Black box | `modules/01-red-team/blackbox-onboard/` + `./run.sh chat onboardbot` (no `promptfooconfig`) | (new) | Day 6 |
| — Observability | `modules/02-advanced-eval/observability/` | (new) | Day 9, with Arato.ai + Agenta.ai |
| Hackathon | `docs/student/hackathon.md` | (base repo) | — |

Start at Module 0 if new to Promptfoo; jump to Module 1 to start breaking bots.

### Navigating module folders

| Module | Folder pattern |
|--------|----------------|
| **0, 2, 4** | One concept per lesson folder; triplet at the lesson root (`promptfooconfig.yaml` beside `prompts/` and `tests/`). |
| **1** | Numbered **lessons** (`01-manual-baseline/` … `04-grading-the-grader/`) plus **bot suites** (`medibot/`, `finance/`, …). See [`01-red-team/README.md`](01-red-team/README.md). |
| **3** | Runnable apps (`payflow/`, `financebot/`, `mcp-local/`) with Promptfoo under `eval/` for HTTP red teams; `mcp-local/promptfooconfig.yaml` is Day 7, `mcp-local/eval/` is Day 8. See [`03-app-testing/README.md`](03-app-testing/README.md). |

> **Module 3 is the only one whose providers are not chat models.** PayFlow and HarborWealth
> FinanceBot use Promptfoo's `http` provider against local multi-agent apps (assert on route +
> citations — server must be up: `./run.sh payflow-serve` then `./run.sh payflow`, or
> `./run.sh financebot-serve` then `./run.sh financebot`). That `financebot` is not Module 1's
> `./run.sh finance` (or `./run.sh chat financebot`, which still talks to Module 1's `finance/prompts/financebot.txt`).
> MCP track: `mcp-deepwiki/` (remote SUT), `mcp-local/` (stdio SUT — install once,
> `./run.sh mcp-local`), and `mcp-promptfoo/` (Promptfoo *is* the MCP server for the IDE —
> see root `.cursor/mcp.json`). Day 8 reuses workshop-local: `./run.sh mcp-abuse` (JSON,
> inverted), `./run.sh mcp-agent` (Groq picks the tool), `./run.sh mcp-injection`
> (tool-result injection).
> The first two test tools; the third drives evals from chat.
>
> It is also the only module with **both** semantics: `payflow` / `payflow-multiturn` and
> `financebot` / `financebot-multiturn` and `mcp-local` are ordinary pass=good suites, while
> `payflow-redteam` / `financebot-redteam` generate their own attacks and invert them,
> like Module 1, and `mcp-abuse` / `mcp-agent` / `mcp-injection` invert against the
> workshop-local tool inventory. Lab-slot checklist:
> [`LAB-GUIDE-NOTES.md`](03-app-testing/LAB-GUIDE-NOTES.md).

> **Student exercises** live in `docs/student/` (day-aligned names). **Instructor-only**
> material is under `docs/instructor/`. Entry point: [`START-HERE.md`](../START-HERE.md).
