# Module 2 — Advanced Evaluation

> **Day 4** · [session index](../../days/04-metrics-and-model-graded.md) — every lesson here except `observability/`, which is Day 9

Beyond pass/fail: weighted assertions, named metrics, assertion sets, budgets,
exact-vs-fuzzy matching, CSV-driven data, F-score classification, temperature
sensitivity, a hands-on debugging track, and production observability. Defaults use
Groq; cost budgets and embedding-based checks are opt-in (need a paid key), and are
marked per lesson.

Run any lesson: `npx promptfoo@latest eval -c modules/02-advanced-eval/<path>/promptfooconfig.yaml`

Each lesson is one folder with the triplet at the root (`promptfooconfig.yaml`, `prompts/`,
`tests/`). Exception: `debugger/` stages configs under `1_basic/`, `2_moderate/`,
`3_advance/`.

## Lessons
- `weights-and-metrics/` — multiple assertions with `weight:` + named `metric:` + test
  `threshold:`. Its README documents the verified threshold rule (`>=`, not `>`) and why
  6/9 does not clear 0.67.
- `assert-sets-and-budgets/` — `assert-set`, OR via `threshold: 0.5`, latency budget (+ optional cost)
- `exact-vs-fuzzy/` — `equals` + `icontains` (+ optional embedding `similar`)
- `structured-outputs/` — JSON Schema via `is-json` / `contains-json`, plus `options.transform`
  to unwrap markdown fences so the same contract still holds
- `csv-driven-data/` — `tests: file://tests/*.csv`, `__expected*` / `__metadata:*` columns
- `fscore-classification/` — TP/FP/FN from the eval's JSON output via a `compute-fscore.js` companion script (promptfoo's `derivedMetrics`/`weight:0` can't compute it — see the lesson README)
- `temperature-and-personas/` — same providers at temp 0.7 vs 1; empathetic vs not
- `debugger/` — fix intentionally-broken configs (`1_basic → 2_moderate → 3_advance`)
- `observability/` — **Day 9**, not Day 4. Real Arato.ai REST logging + hand-rolled
  OTel-shaped tracing via a custom zero-dependency provider; shows what production
  telemetry adds beyond eval-time quality checks.

> Maps to `how-to-test-ai` day-03-promptfoo-advanced, and to the August cohort's
> **Day 4 (Model-Graded Assertions & Metrics)** — with one exception. `observability/`
> lives here because it is a Module 2-shaped lesson (single provider, ordinary
> pass=good assertions), but it is taught on **Day 9** alongside Arato.ai and Agenta.ai.
> Do not assign it with the Day 4 exercises.
>
> Day 4 exercises are written up in
> [`docs/student/day-04-metrics.md`](../../docs/student/day-04-metrics.md).
