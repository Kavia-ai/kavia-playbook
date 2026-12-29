#!/usr/bin/env bash
# Offline tests for the toolkit's safety helpers (no AWS access needed):
#   - require_guard_config fails closed when GUARD_PROD_ACCOUNTS is empty
#   - owned_by_toolkit accepts a resource only when both ownership tags match
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# shellcheck disable=SC1091
source scripts/lib.sh
TAG_PROJECT="pq-tls-sandbox"

FAILURES=0
expect() { # expect <pass|fail> <description> <command...>
  local want="$1" desc="$2"; shift 2
  local got="fail"
  if "$@" >/dev/null 2>&1; then got="pass"; fi
  if [[ "$got" == "$want" ]]; then
    echo "PASS  $desc"
  else
    echo "FAIL  $desc (expected $want, got $got)" >&2
    FAILURES=$((FAILURES + 1))
  fi
}

tab=$'\t'

# --- ownership tags -----------------------------------------------------------------
both="ManagedBy${tab}pq-tls-toolkit
Project${tab}pq-tls-sandbox
Name${tab}anything"
only_managed="ManagedBy${tab}pq-tls-toolkit"
only_project="Project${tab}pq-tls-sandbox"
wrong_project="ManagedBy${tab}pq-tls-toolkit
Project${tab}someone-elses-project"
wrong_manager="ManagedBy${tab}terraform
Project${tab}pq-tls-sandbox"

expect pass "both ownership tags present"          bash -c 'source scripts/lib.sh; TAG_PROJECT=pq-tls-sandbox; owned_by_toolkit <<<"$1"' _ "$both"
expect fail "only ManagedBy tag"                   bash -c 'source scripts/lib.sh; TAG_PROJECT=pq-tls-sandbox; owned_by_toolkit <<<"$1"' _ "$only_managed"
expect fail "only Project tag"                     bash -c 'source scripts/lib.sh; TAG_PROJECT=pq-tls-sandbox; owned_by_toolkit <<<"$1"' _ "$only_project"
expect fail "Project tag for a different project"  bash -c 'source scripts/lib.sh; TAG_PROJECT=pq-tls-sandbox; owned_by_toolkit <<<"$1"' _ "$wrong_project"
expect fail "ManagedBy set to another tool"        bash -c 'source scripts/lib.sh; TAG_PROJECT=pq-tls-sandbox; owned_by_toolkit <<<"$1"' _ "$wrong_manager"
expect fail "no tags at all"                       bash -c 'source scripts/lib.sh; TAG_PROJECT=pq-tls-sandbox; owned_by_toolkit <<<""'

# --- fail-closed production guard ---------------------------------------------------
expect fail "empty guard list is refused"          bash -c 'source scripts/lib.sh; GUARD_PROD_ACCOUNTS=""; unset ALLOW_EMPTY_GUARD; require_guard_config'
expect fail "blank guard list is refused"          bash -c 'source scripts/lib.sh; GUARD_PROD_ACCOUNTS="   "; unset ALLOW_EMPTY_GUARD; require_guard_config'
expect pass "configured guard list is accepted"    bash -c 'source scripts/lib.sh; GUARD_PROD_ACCOUNTS="111111111111"; unset ALLOW_EMPTY_GUARD; require_guard_config'
expect pass "explicit override allows empty list"  bash -c 'source scripts/lib.sh; GUARD_PROD_ACCOUNTS=""; ALLOW_EMPTY_GUARD=1; require_guard_config'

if [[ "$FAILURES" -gt 0 ]]; then
  echo "$FAILURES safety test(s) failed" >&2
  exit 1
fi
echo "ALL SAFETY TESTS PASS"
