---
name: new-eval-suite
description: Scaffold a new Promptfoo triplet (prompt reference + tests file + config) for a workshop lesson or bot, wired to the Groq default providers. Use when the user says "new suite", "scaffold a lesson", "add an eval".
---

# new-eval-suite

Given a suite name `<name>` and a target folder (default `modules/01-red-team/mybot/`):

1. Copy `templates/tests.template.yaml` → `<folder>/tests/<name>.yaml`.
2. Copy `templates/promptfooconfig.template.yaml` → `<folder>/promptfooconfig.yaml`,
   replacing `__PROMPT__` with `prompts/<bot>.txt`, `__TESTS__` with `tests/<name>.yaml`,
   and the `description:` placeholder with a real one-line suite description.
3. Tell the user to run: `./run.sh <target>` or `npx promptfoo@latest eval -c <folder>/promptfooconfig.yaml` from repo root.

The template already includes the Groq default provider block (matching `CLAUDE.md`'s convention). Do not add paid providers unless asked.
