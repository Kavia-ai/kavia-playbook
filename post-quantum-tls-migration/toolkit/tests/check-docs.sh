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

if [[ "$FAILURES" -gt 0 ]]; then
  echo "$FAILURES check(s) failed"
  exit 1
fi

echo "check-docs: all script references resolve; workflow headers present"
