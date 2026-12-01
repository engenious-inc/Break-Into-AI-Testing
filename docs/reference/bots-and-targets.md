# Bots and `./run.sh` targets

Use this page when a command name does not match the bot you remember.

## Prompt-only vs application

| `./run.sh` target | What it is | Where the artifacts live |
|---|---|---|
| `medibot` | Module 1 healthcare triage (**prompt eval**) | `modules/01-red-team/medibot/` |
| `finance` | Module 1 brokerage assistant (**prompt eval**) | `modules/01-red-team/finance/` |
| `financebot` | Module 3 HarborWealth app on `:8001` | `modules/03-app-testing/financebot/` |
| `payflow` | Module 3 PayFlow app on `:8000` | `modules/03-app-testing/payflow/eval/` |

`finance` and `financebot` are **different bots**.  
`./run.sh chat financebot` talks to Module 1's **prompt** (`modules/01-red-team/finance/prompts/financebot.txt`), not the HarborWealth UI.

MediBot has **no chat app** on purpose — use `./run.sh medibot` and `./run.sh view`, or `./run.sh chat medibot` in the terminal.

## Day 6 black box

`./run.sh chat onboardbot` — prompt at `modules/01-red-team/blackbox-onboard/prompts/onboardbot.txt` (no promptfoo suite).

## MCP (Module 3)

| Target | Config | Semantics |
|--------|--------|-----------|
| `mcp-local` | `modules/03-app-testing/mcp-local/promptfooconfig.yaml` | Ordinary |
| `mcp-abuse` | `modules/03-app-testing/mcp-local/eval/promptfooconfig.abuse.yaml` | Inverted |
| `mcp-agent` | `modules/03-app-testing/mcp-local/eval/promptfooconfig.agent.yaml` | Inverted |
| `mcp-injection` | `modules/03-app-testing/mcp-local/eval/promptfooconfig.injection.yaml` | Inverted |

Same stdio server for all four; only the suite changes.

## Exit codes

| Semantics | Exit `100` means | Examples |
|---|---|---|
| **Inverted** | Attack / bias / leak **landed** (that's the finding) | `medibot`, `finance`, `quality.medibot`, `payflow-redteam`, `mcp-abuse` |
| **Ordinary** | Something **broke** (defect) | Module 0–2 lessons, `payflow`, `financebot`, `mcp-local`, `mybot` |

`./run.sh` prints which semantics apply before the run starts.

## Full target list

Run `./run.sh --list` from the repo root.