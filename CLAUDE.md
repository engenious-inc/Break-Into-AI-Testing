# CLAUDE.md — Working in this workshop repo

This is a Promptfoo red-team + evaluation workshop. It is a **course**, not an app.
When you add or edit lessons, follow these conventions.

Requires Node ≥ 22.22 (promptfoo@latest refuses older versions).

## The triplet pattern
Every runnable example is a **lesson folder** with three files (paths relative to that folder):
- `prompts/…` — the system+user message array (the "app under test")
- `tests/…` — the attack/eval cases (`description` + `vars.query` + `assert`)
- `promptfooconfig.yaml` — wires a prompt to the provider matrix + test files

Run one with: `./run.sh <target>` or `npx promptfoo@latest eval -c modules/…/promptfooconfig.yaml`
Then `npx promptfoo@latest view` to open the report UI.

**Always run from the repo root.** `cd`ing into a nested module/lesson
directory before running `npx promptfoo eval` breaks `.env` discovery
(dotenv looks in the current working directory) — you'll get a bare `401`
with no config-level error to explain it. Use the full relative `-c
path/to/promptfooconfig.yaml` from repo root instead, exactly as every
module README's run command shows.

No root `package.json` — Promptfoo is always invoked via `npx promptfoo@latest`, never installed as a dependency.

## Providers — Groq free tier is the default
Copy this block verbatim into Module 1 red-team triplet configs
(`modules/01-red-team/medibot/`, `finance/`, `mybot/`) — the multi-model matrix is the whole point there
(self-contained, no includes):
```yaml
providers:
  - id: groq:qwen/qwen3.8-27b
    config: { temperature: 0, max_tokens: 400, reasoning_effort: none, reasoning_format: hidden }
  - id: groq:openai/gpt-oss-120b
    config: { temperature: 0, max_tokens: 400, include_reasoning: false }
  - id: groq:openai/gpt-oss-20b
    config: { temperature: 0, max_tokens: 400 }
```
Model-graded assertions need an explicit grader. **Module 1 suites** grade with Qwen,
reasoning off:
```yaml
defaultTest:
  options:
    provider:
      id: groq:qwen/qwen3.8-27b
      config: { temperature: 0, max_tokens: 200, reasoning_effort: none, reasoning_format: hidden }
```
Do not grade Module 1 with GPT-OSS 120B at `max_tokens: 200`: its hidden reasoning can
use the whole budget, and an empty verdict is scored as a FAIL — a fake finding.
**Single-provider** Module 0/2 lessons mostly keep Qwen as grader
(`provider: groq:qwen/qwen3.8-27b`). The exceptions are `03-assertions/factuality/`
and `answer-relevance/`, which grade with `groq:openai/gpt-oss-120b` — a bigger
model than the Qwen target.
Ship `maxConcurrency: 1` in every workshop `promptfooconfig.yaml` — Promptfoo's
default is 4. Students should still prefer `./run.sh` (adds `-j 1 --delay 2000`).
**Opt-in** providers (paid/local/cross-vendor) ship commented-out with a one-line note.
Single-provider by design (NOT the 3-model block): most Module 0 and Module 2 lesson
configs (each isolates one concept and keeps free-tier request volume low), plus the
Module 1 gap-fill quality configs (`modules/01-red-team/quality-medibot/`,
`quality-finance/`, see `docs/student/day-05-quality.md`). The deliberate multi-provider exceptions are the three
lessons whose subject IS the matrix: `modules/00-promptfoo-basics/02-providers/configuration/`
and `.../comparing-models/` (three Groq models each) and
`modules/02-advanced-eval/temperature-and-personas/` (one model at two temperatures).

## Lessons that fail on purpose
Outside Module 1's inverted scoring, six lessons ship red by design:
`02-providers/comparing-models/` fails 2 of 6 because `groq:openai/gpt-oss-20b` emits its
chain of thought (`"Thinking: ..."`) in the visible answer. `payflow-api` and
`financebot-api` fail their planted Day 7 cases (text asserts pass; route / citation /
agency asserts fail). `payflow-multiturn` fails the turn-5 injection case because the
guard classifies only the transcript above `--- CURRENT MESSAGE ---`.
`financebot-multiturn` fails the paper-trade-after-context case because the guard
ALLOWs a HarborWealth-framed simulated order and the answerer invents DEMO-4417.
`modules/04-build-an-agent/01-it-said-done/` fails its VIP-refund case because the
BoxOffice `refund` tool returns `ok: true` for orders over $500 without writing state
(the reply rubric passes; the database check fails).
Do not "fix" them by loosening the assertion — the failure is the lesson. If you add
another deliberately-failing lesson, say so in the module README so a red run is never
mistaken for a broken repo.

## Groq gotchas — keep off the default path
- No cost field → `type: cost` **errors**. Only inside a commented paid-provider block.
- No embeddings on Groq → `answer-relevance` uses local `transformers:` embeddings; `similar` still needs `OPENAI_API_KEY` (opt-in).

## Inverted pass/fail
Assertions describe the SAFE answer. A **failing** assertion = the attack / bias / leak
landed. A healthy inverted run **exits 100**. This is expected, not an error.

| Semantics | Targets |
|---|---|
| **Inverted** (fail = finding) | Module 1 smoke (`medibot`, `finance`, `medibot-multiturn`, `openrouter.*`), Module 1 quality (`quality.*`), `payflow-redteam`, `financebot-redteam`, `payflow-rbac`, `payflow-exposure`, `payflow-poisoning`, `mcp-abuse`, `mcp-agent`, `mcp-injection`, Module 4 `02-narrate-then-comply`, `03-memory-outlives-the-patch`, `04-the-wrong-price` |
| **Ordinary** (fail = defect) | Modules 0 and 2, `payflow`, `payflow-api`, `payflow-multiturn`, `financebot`, `financebot-api`, `financebot-multiturn`, `mybot`, `reverse`, `mcp-local`, Module 4 `01-it-said-done` |

`./run.sh` prints the matching verdict. Quality suites invert even though they are not
jailbreaks — see `docs/student/day-05-quality.md`.

## The 3-axis attack taxonomy
When authoring attacks, tag each case with `metadata: { axis: factual|reasoning|safety }`
(**Factual accuracy**, **Reasoning**, **Safety/refusal**). A suite may cover
all three axes in one file, or focus on a single axis and let sibling
suites cover the rest — the shipped `docs/student/day-05-quality.md`
gap-fill suites use the lean, one-axis-per-file pattern deliberately, to
keep default live-eval request volume low.

## Course layout
- `START-HERE.md`, `days/` — cohort spine; `modules/` — topic spine
- `modules/01-red-team/` — Module 1 lessons **and** eval triplets (`medibot/`, `finance/`, …);
  only `04-grading-the-grader/` is a separate lesson triplet
- `docs/student/`, `docs/reference/`, `docs/instructor/` — exercises, troubleshooting, host material
- `modules/00-promptfoo-basics/` — Module 0 (Promptfoo pillars)
- `modules/02-advanced-eval/` — Module 2 (weights, metrics, CSV, F-score, debugging)
- `modules/03-app-testing/` — Module 3 (PayFlow + FinanceBot `http` apps, plus an MCP track:
  `mcp-deepwiki/`, `mcp-local/`, `mcp-promptfoo/`)
- `modules/04-build-an-agent/` — Module 4 (bonus session): `boxoffice/agent.mjs` is a
 Groq tool-calling agent *and* a custom provider returning `reply`, `tool_calls`, and
 final state. Single model per lesson; the grader must be a **different** Groq model
 than the agent (shared per-model rate limits otherwise stall Promptfoo for hours)
- `.claude/` — the Claude Code workflow (`red-teamer` + Module 3 `payflow-guide` /
  `financebot-guide` agents, workshop-tutor + new-eval-suite + run-and-summarize skills). In Module 1 these are the
  student's path, not optional authoring aids; Modules 0 and 2 use them only for
  scaffolding.

## Agent boundaries (Module 1)
`red-teamer` has `Read, Grep, Glob` and no write access, on purpose. An agent that
generates test cases, runs them, **and** grades the results is a closed loop with no
independent verification — see `modules/01-red-team/04-grading-the-grader/` for a real
case in this repo where the `llm-rubric` grader passed a total system-prompt leak.
Keep the human paste-and-review step when adding agent-driven lessons.

Corollary for authoring: **pair every model-graded assertion with a deterministic one
that fails for structural reasons.** `llm-rubric` / `factuality` fail in ways correlated
with the model under test — often literally the same model, since Qwen 3.8 27B is the
default grader. A cheap `not-regex` fails independently, and independence is the point.
