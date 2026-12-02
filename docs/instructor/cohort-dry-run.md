# Cohort dry-run (host checklist)

Quick smoke path after a layout or dependency change. Run from the **repository root**
with a valid `.env` (`GROQ_API_KEY`). Expect Groq free-tier pacing (`-j 1 --delay 2000` is the default in `./run.sh`).
Module 1 suites grade with Qwen (reasoning off). A full uncached Module 1 run can still
stall after a Groq `429`; if there is no progress for ~2 minutes, Ctrl-C and rerun —
finished cells come from cache.

## Automated gates (no API spend)

```bash
./scripts/check-day-index.sh    # every config claimed by exactly one day page
bash -n run.sh setup.sh preflight.sh scripts/*.sh
./run.sh --list
```

## Session spot-checks

| Session | Command | Healthy signal |
|---------|---------|----------------|
| Day 5 — Module 1 | `./preflight.sh` then `./run.sh medibot` | Preflight READY; MediBot **exit 100** with some failures (inverted — attacks landed) |
| Day 6 — Black box | `./run.sh chat onboardbot` | Transcript loads; `/quit` exits |
| Day 7 — Module 3 | `npm install --prefix modules/03-app-testing/mcp-local` (once) then `./run.sh mcp-local` | Ordinary pass=good — green run |
| Day 7 — PayFlow (optional) | `./run.sh payflow-serve` (terminal 2) then `./run.sh payflow-health` and `./run.sh payflow` | Health OK; eval completes |
| Day 8 — MCP inverted | `./run.sh mcp-abuse` | **exit 100** (inverted) |

Day 5 can sit on Groq for 20–30 minutes when the grader shares the same model family as
the targets — that is rate limiting, not a broken config.

## Docs students open that night

- Day 5: [`days/05-red-teaming.md`](../../days/05-red-teaming.md), [`modules/01-red-team/README.md`](../../modules/01-red-team/README.md)
- Day 6: [`days/06-black-box-testing.md`](../../days/06-black-box-testing.md)
- Day 7: [`days/07-testing-an-application.md`](../../days/07-testing-an-application.md), [`modules/03-app-testing/README.md`](../../modules/03-app-testing/README.md)

## Merge readiness (structural)

After a large move, confirm git recorded renames (`git diff --stat main...HEAD` shows `R`
lines) and `./preflight.sh` reports **Module config file references resolve**.