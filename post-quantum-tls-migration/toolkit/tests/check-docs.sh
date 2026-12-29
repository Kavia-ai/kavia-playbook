#!/usr/bin/env bash
# Lint the playbook use case: every script path referenced in prose must exist,
# and every Kavia workflow must carry a name/description YAML header.
# Run from anywhere: bash toolkit/tests/check-docs.sh
set -euo pipefail

USE_CASE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$USE_CASE_ROOT"

FAILURES=0

# --- script path references ---------------------------------------------------
while IFS= read -r ref; do
  [[ -n "$ref" ]] || continue
  if [[ "$ref" == toolkit/* ]]; then
    path="$ref"
  else
    path="toolkit/$ref"
  fi
  if [[ ! -f "$path" ]]; then
    echo "MISSING: $ref (referenced in prose, expected at $path)"
    FAILURES=$((FAILURES + 1))
  fi
done < <(grep -rhoE '(toolkit/)?scripts/[a-z-]+\.sh' \
  README.md getting-started.md skills .kavia toolkit 2>/dev/null | sort -u)

# --- workflow YAML headers ------------------------------------------------------
shopt -s nullglob
for wf in .kavia/workflows/*.md; do
  if [[ "$(head -1 "$wf")" != "---" ]]; then
    echo "NO FRONTMATTER: $wf"
    FAILURES=$((FAILURES + 1))
    continue
  fi
  grep -q '^name: ' "$wf" || { echo "NO name: $wf"; FAILURES=$((FAILURES + 1)); }
  grep -q '^description: ' "$wf" || { echo "NO description: $wf"; FAILURES=$((FAILURES + 1)); }
done

# --- Kavia.md / AGENTS.md guides ------------------------------------------------------
# Each Kavia.md needs a byte-identical AGENTS.md beside it, at most 200 lines, and
# relative links that resolve.
GUIDE_COUNT=0
while IFS= read -r guide; do
  GUIDE_COUNT=$((GUIDE_COUNT + 1))
  dir="$(dirname "$guide")"
  agents="$dir/AGENTS.md"
  if [[ ! -f "$agents" ]]; then
    echo "MISSING AGENTS.md next to $guide"
    FAILURES=$((FAILURES + 1))
  elif ! cmp -s "$guide" "$agents"; then
    echo "NOT BYTE-IDENTICAL: $guide and $agents"
    FAILURES=$((FAILURES + 1))
  fi
  lines="$(wc -l <"$guide" | tr -d ' ')"
  if [[ "$lines" -gt 200 ]]; then
    echo "TOO LONG: $guide has $lines lines (max 200)"
    FAILURES=$((FAILURES + 1))
  fi
  while IFS= read -r link; do
    case "$link" in ''|http*|mailto:*) continue ;; esac
    if [[ ! -e "$dir/$link" ]]; then
      echo "BROKEN LINK in $guide: $link"
      FAILURES=$((FAILURES + 1))
    fi
  done < <(grep -oE '\]\([^)]+\)' "$guide" | sed -E 's/^\]\(//; s/\)$//; s/#.*//')
done < <(find . -name Kavia.md -not -path './.git/*' | sort)
[[ "$GUIDE_COUNT" -gt 0 ]] || { echo "NO Kavia.md guides found"; FAILURES=$((FAILURES + 1)); }

if [[ "$FAILURES" -gt 0 ]]; then
  echo "$FAILURES check(s) failed"
  exit 1
fi

echo "check-docs: script references resolve; workflow headers present; $GUIDE_COUNT guide pair(s) valid"
