#!/usr/bin/env bash
# Fixture test for analyze-logs.sh: the sample log contains known counts:
#   X25519MLKEM768 x3, SecP256r1MLKEM768 x1, X25519 x2, secp256r1 x1
#   TLSv1.3 x6, TLSv1.2 x1; 7 latency samples (min 1.2, max 5.0)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

OUT="$(scripts/analyze-logs.sh --fixture tests/conn_log_sample.log)"

check() {
  local desc="$1" pattern="$2"
  if grep -qE "$pattern" <<<"$OUT"; then
    echo "PASS  $desc"
  else
    echo "FAIL  $desc (pattern: $pattern)" >&2
    exit 1
  fi
}

check "X25519MLKEM768 count"      '\| X25519MLKEM768 \| 3 \|'
check "SecP256r1MLKEM768 count"   '\| SecP256r1MLKEM768 \| 1 \|'
check "X25519 count"              '\| X25519 \| 2 \|'
check "secp256r1 count"           '\| secp256r1 \| 1 \|'
check "TLSv1.3 count"             '\| TLSv1.3 \| 6 \|'
check "TLSv1.2 count"             '\| TLSv1.2 \| 1 \|'
check "latency min"               '1\.200'
check "latency max"               '5\.000'
check "latency samples"           '\| 7 \|$|\| 7 \| '

echo "ALL FIXTURE TESTS PASS"
