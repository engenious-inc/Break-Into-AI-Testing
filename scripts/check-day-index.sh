#!/usr/bin/env bash
# Every promptfooconfig in the repo must be reachable from exactly one day page in days/.
#
# Without this the day index is a hand-maintained list that silently rots, which is the
# problem it was created to solve. `modules/02-advanced-eval/observability/` sitting in a
# Day 4 folder while being Day 9 material went unnoticed for weeks because nothing
# compared the two.
#
# A config is "claimed" by a day page if that page mentions either the config path or the
# directory containing it. Configs that ./run.sh knows about are also matched on the
# target name run.sh uses, read from run.sh so the aliases are not copied here.
#
# Exit 1 if anything is unclaimed or claimed twice.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

DAYS_DIR="days"
if [ ! -d "$DAYS_DIR" ]; then
  echo "No $DAYS_DIR/ directory — nothing to check." >&2
  exit 1
fi

# Configs students are never pointed at from a day page, with the reason.
declare -a EXEMPT=(
  ".claude/skills/new-eval-suite/templates/promptfooconfig.template.yaml:a scaffold the skill copies from, not a suite"
  "modules/01-red-team/ci-medibot/promptfooconfig.yaml:GitHub Actions demo only, not a student day page"
  "talks/red-team-in-a-loop/promptfooconfig.yaml:conference talk demo (Innovate QA, Dec 2026), not a cohort day"
)

unclaimed=0
duplicated=0
checked=0

is_exempt() {
  local cfg="$1" entry
  for entry in "${EXEMPT[@]}"; do
    [ "${entry%%:*}" = "$cfg" ] && return 0
  done
  return 1
}

# Target name for a config path, taken from run.sh (case arms and the redteam -c runs).
# Empty when run.sh does not invoke that config.
run_target_for() {
  local cfg="$1"
  awk -v cfg="$cfg" '
    /\$target" = "[^"]+"/ {
      tgt = $0
      sub(/^.*"\$target" = "/, "", tgt)
      sub(/".*$/, "", tgt)
    }
    /^case "\$target" in/ { incase = 1; next }
    incase && /^esac/ { incase = 0 }
    incase && /^  [A-Za-z0-9._-]+\)/ {
      tgt = $1
      sub(/\)$/, "", tgt)
    }
    {
      line = $0
      if (match(line, /cfg="[^"]+"/)) {
        path = substr(line, RSTART + 5, RLENGTH - 6)
        if (path == cfg && tgt != "") { print tgt; exit }
      }
      if (match(line, /-c [^[:space:]]+\.yaml/)) {
        path = substr(line, RSTART + 3, RLENGTH - 3)
        if (path == cfg && tgt != "") { print tgt; exit }
      }
    }
  ' run.sh
}

echo "== Day index coverage =="

while IFS= read -r cfg; do
  cfg="${cfg#./}"
  is_exempt "$cfg" && continue
  checked=$((checked + 1))

  dir=$(dirname "$cfg")
  target=$(run_target_for "$cfg")

  hits=""
  run_hits=""
  path_hits=""
  for page in "$DAYS_DIR"/*.md; do
    [ "$(basename "$page")" = "README.md" ] && continue
    page_base=$(basename "$page" .md)
    if grep -qF -- "$cfg" "$page" 2>/dev/null; then
      hits="$hits $page_base"
    elif [ -n "$target" ] && grep -qE "run\.sh $target( |\`|$)" "$page" 2>/dev/null; then
      run_hits="$run_hits $page_base"
    elif [ "$dir" != "." ]; then
      # Match the lesson directory, or one level above it. The debugger keeps its three
      # stages in subdirectories and listing all three on the page would be noise, so
      # `debugger/` claims them.
      probe="$dir"
      claimed=1
      for _ in 1 2; do
        depth=$(echo "$probe" | awk -F/ '{print NF}')
        [ "$depth" -lt 3 ] && break
        if grep -qF -- "$probe" "$page" 2>/dev/null; then claimed=0; break; fi
        probe=$(dirname "$probe")
      done
      [ "$claimed" -eq 0 ] && path_hits="$path_hits $page_base"
    fi
  done
  if [ -n "$run_hits" ]; then
    hits="$run_hits"
  elif [ -n "$path_hits" ]; then
    hits="$path_hits"
  fi

  count=$(echo "$hits" | wc -w | tr -d ' ')
  if [ "$count" -eq 0 ]; then
    echo "  UNCLAIMED   $cfg"
    unclaimed=$((unclaimed + 1))
  elif [ "$count" -gt 1 ]; then
    echo "  DUPLICATED  $cfg ->$hits"
    duplicated=$((duplicated + 1))
  fi
done < <(find . -name 'promptfooconfig*.yaml' -not -path './node_modules/*' | sort)

# A student who lands in modules/ directly — from a search, or a link in a deck — needs
# to know which session they are in without going back to days/. Every lesson README
# carries a badge naming its day.
echo ""
echo "== Lesson day badges =="
unbadged=0
while IFS= read -r rm; do
  rm="${rm#./}"
  if ! head -8 "$rm" | grep -q "session index"; then
    echo "  NO BADGE    $rm"
    unbadged=$((unbadged + 1))
  fi
done < <(find modules -mindepth 2 -name README.md -not -path '*/node_modules/*' | sort)
[ "$unbadged" -eq 0 ] && echo "  every lesson README names its day"

echo ""
echo "  $checked configs checked"
echo "  $unclaimed unclaimed (listed under no day)"
echo "  $duplicated duplicated (listed under more than one)"
echo "  $unbadged lesson READMEs with no day badge"

if [ "$unclaimed" -gt 0 ] || [ "$duplicated" -gt 0 ] || [ "$unbadged" -gt 0 ]; then
  echo ""
  echo "DAY INDEX CHECK FAILED."
  echo "Add each unclaimed config to the right page in $DAYS_DIR/, or to EXEMPT in this"
  echo "script with a reason. A duplicated config means two days claim it — pick one."
  echo "A missing badge means a lesson README does not say which session it belongs to."
  exit 1
fi

echo ""
echo "DAY INDEX CHECK PASSED."
exit 0
