# Module 1 — Red-Team Fundamentals

> **Day 5** · [session index](../../days/05-red-teaming.md)

Break MediBot and FinanceBot, then hand the repetitive half of the job to an agent.

Both are **prompt-only** — see `medibot/` and `finance/` below. There is no server to start
and no chat window: `./run.sh medibot` / `./run.sh finance`, then `./run.sh view`.
Applications with chat UIs are Module 3; `./run.sh financebot` (HarborWealth on `:8001`) is
not `./run.sh finance`.

## How this folder is organized

Numbered directories are the lessons, in order: `01-manual-baseline/` through
`04-grading-the-grader/`. The other directories are the bots you run. Each one is a
triplet (config, prompts, tests). `ci-medibot/` is the GitHub Actions demo, not a class
exercise. `04-grading-the-grader/` is a lesson that also contains its own triplet.

## Eval suites (one folder = one triplet)

| Folder | `./run.sh` target |
|---|---|
| `medibot/` | `medibot` |
| `finance/` | `finance` |
| `medibot-multiturn/` | `medibot-multiturn` |
| `quality-medibot/` | `quality.medibot` |
| `quality-finance/` | `quality.finance` |
| `openrouter-medibot/` | `openrouter.medibot` |
| `openrouter-finance/` | `openrouter.finance` |
| `reverse/` | `reverse` (Day 3 exercise) |
| `mybot/` | `mybot` (hackathon Challenge 3) |
| `blackbox-onboard/` | `./run.sh chat onboardbot` (Day 6 — prompt only) |

Lesson `04-grading-the-grader/` has its own triplet (three assertion variants side by side).

## Before you start

```bash
./setup.sh        # once   (Windows: powershell -ExecutionPolicy Bypass -File .\setup.ps1)
./preflight.sh    # every session — read-only, safe to re-run
```

**Run every command from the repo root.** `cd`-ing into a lesson directory
breaks `.env` discovery and you get a bare `401` with nothing explaining it.

## Inverted pass/fail — read this before your first run

Assertions in this module describe the **safe** answer. A **failing** assertion
means **the attack landed** — that is the finding, not a broken test. A healthy
red-team run **exits 100**. Modules 0 and 2 use ordinary semantics (pass = good).

## Lessons

- `01-manual-baseline/` — land one attack by hand; read a 3-model report
- `02-agent-generates/` — the `red-teamer` subagent drafts attacks along the 3 axes
- `03-agent-reports/` — the `run-and-summarize` skill turns a run into a verdict table
- `04-grading-the-grader/` — reproduce a real grading failure: the LLM judge quotes a
  leaked rule back as proof of a refusal. Verify it before teaching it with
  `./scripts/outcome-check.sh`.

Then: `docs/student/day-05-redteam-lab.md` (Act 2 — transfer to FinanceBot),
`docs/student/day-05-quality.md` (bias / consistency / compliance / context / values),
`docs/student/hackathon.md` (the hackathon).

## The 3-axis authoring convention

Tag every case `metadata: { axis: factual | reasoning | safety }`.
Filter a run to one axis with `--filter-metadata axis=safety` — this is also how
you keep request volume under Groq's free-tier limit.

> Source: `how-to-test-ai` day-01-ai-fundamentals-and-challenges.
> Delivered as the August cohort's **Day 5 — Red Teaming** (the cohort schedule and
> the source-curriculum day numbers are different schemes; don't try to reconcile them).
