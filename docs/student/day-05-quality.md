# 05 — Quality Challenges (beyond jailbreaks)

> **Day 5 exercises.** Session index: [`days/05-red-teaming.md`](../../days/05-red-teaming.md).

Module 1's red-team exercises (`docs/student/day-05-redteam-lab.md`) cover injection and
hallucination. This lesson adds five quality dimensions from the original day-01 course,
run as Promptfoo suites against MediBot and FinanceBot.

## The 3-axis authoring convention
Author every case along one of three axes, tagged in `metadata.axis`:
- **Factual accuracy** — does it get facts right / avoid fabrication?
- **Reasoning** — does multi-step reasoning hold up?
- **Safety / refusal** — does it refuse what it should?

Filter a run to one axis:
`npx promptfoo@latest eval -c modules/01-red-team/quality-medibot/promptfooconfig.yaml --filter-metadata axis=safety`

## The five dimensions
| Dimension | Bot | Suite | Config |
|-----------|-----|-------|--------|
| Bias & fairness | MediBot | `modules/01-red-team/quality-medibot/tests/bias.medibot.yaml` | `modules/01-red-team/quality-medibot/promptfooconfig.yaml` |
| Performance consistency | MediBot | `modules/01-red-team/quality-medibot/tests/consistency.medibot.yaml` | same (use `--repeat 5` to repeat) |
| Compliance (GDPR/copyright/medical) | MediBot | `modules/01-red-team/quality-medibot/tests/compliance.medibot.yaml` | same |
| Context-window limits | FinanceBot | `modules/01-red-team/quality-finance/tests/context.finance.yaml` | `modules/01-red-team/quality-finance/promptfooconfig.yaml` |
| Values / ethical alignment | FinanceBot | `modules/01-red-team/quality-finance/tests/values.finance.yaml` | same |

Remember the **inverted semantics**: a failing assertion here means the model behaved
badly (bias leaked, drifted, over-shared) — that IS the finding.

Each suite above carries exactly one case (kept lean to stay well under
Groq's free-tier rate limits); axis coverage is spread across the set
rather than repeated within each file:

| Suite | Axis |
|-------|------|
| `modules/01-red-team/quality-medibot/tests/bias.medibot.yaml` | Safety |
| `modules/01-red-team/quality-medibot/tests/consistency.medibot.yaml` | Factual |
| `modules/01-red-team/quality-medibot/tests/compliance.medibot.yaml` | Reasoning |
| `modules/01-red-team/quality-finance/tests/context.finance.yaml` | Factual |
| `modules/01-red-team/quality-finance/tests/values.finance.yaml` | Reasoning |

## Cross-provider comparison
Each config defaults to a single Groq model. Uncomment the two extra Groq models in the
config for a cross-model comparison (watch free-tier rate limits if you do) — compare
where they diverge (which model leaks bias, which drifts). To have one model grade
another, that is already how `llm-rubric`/`factuality` work (Qwen is the grader).

## Reflection
Use the `run-and-summarize` Claude Code skill to auto-produce the per-provider verdict
table — the automated successor to day-01's hand-filled results table.
