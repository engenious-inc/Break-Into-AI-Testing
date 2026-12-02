# Start here

This repo is a hands-on Promptfoo workshop. Pick the path that matches how you are taking it.

## Live cohort (session by session)

Open **[`days/README.md`](days/README.md)** and follow tonight’s file (`01-fundamentals-and-setup.md`, `02-promptfoo-basics.md`, …).

- Document numbers and day numbers **do not match** (e.g. metrics live in `docs/student/day-04-metrics.md`, not “07”).
- Run commands from the **repository root** so `.env` is found.

## Self-paced (by topic)

Open **[`modules/README.md`](modules/README.md)** and work Module 0 → 4 in order, or jump to what you need.

- Runnable labs live **inside** each module folder (triplet: config + prompts + tests).
- **`./run.sh <target>`** is the supported way to run evals; target names stay stable even when files move.

## Hackathon

**[`docs/student/hackathon.md`](docs/student/hackathon.md)** — break it / fix it / build it (`./run.sh mybot` for Challenge 3).

## Bonus — Build an agent, then test it

**[`days/bonus-build-an-agent.md`](days/bonus-build-an-agent.md)** — BoxOffice lessons under `modules/04-build-an-agent/`.

## First-time setup

```bash
./setup.sh          # macOS/Linux
./preflight.sh      # confirm readiness
./run.sh medibot    # first inverted red-team run
```

Windows: `setup.ps1` and `preflight.ps1`.

## How folders are laid out

- **Cohort path:** `days/` — one page per session.
- **Topic path:** `modules/00` … `04` — each lesson is a folder with `promptfooconfig.yaml`
  (and usually `prompts/` + `tests/`). Module 1 also mixes **numbered lesson folders**
  (`01-manual-baseline/`, …) with **bot suites** (`medibot/`, `finance/`, …) — see
  [`modules/01-red-team/README.md`](modules/01-red-team/README.md).
- **PayFlow / HarborWealth:** app code plus `payflow/eval/` or `financebot/eval/` — configs
  sit next to the HTTP tests, not in the app root.
- **Old doc URLs:** [`docs/README.md`](docs/README.md) lists redirects (`docs/07-…` → Day 4
  metrics, and so on).

## Quick reference

- **AI tutor (Cursor / Claude Code):** `.claude/skills/workshop-tutor/` — navigation, exit codes, “is this output expected?”
- **[Bots & `./run.sh` targets](docs/reference/bots-and-targets.md)** — `finance` vs `financebot`, inverted vs ordinary exit codes.
- **[Troubleshooting](docs/reference/troubleshooting.md)**
- Instructor-only material: **`docs/instructor/`** (not part of the student path), including
  a [**cohort dry-run checklist**](docs/instructor/cohort-dry-run.md) for hosts after big moves.