#!/usr/bin/env bash
# Task 6 — PQ TLS verification probes against the sandbox ALB.
#   POSITIVE  offer only X25519MLKEM768        -> must negotiate that hybrid group
#   FALLBACK  offer only classical groups      -> must negotiate a classical group
#   DEFAULT   no -groups (OpenSSL 3.5 default) -> expect a hybrid group
#   TLS12     TLS 1.2 only                     -> must succeed (classical, by design)
# Results are appended as JSON lines to reports/tls-verify.json.
# Exit 1 if any assertion fails.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env
require_state ALB_DNS "run scripts/setup-alb.sh first"
mkdir -p "$REPORTS_DIR"

JSON_OUT="$REPORTS_DIR/tls-verify.json"
TS="$(date -u +%FT%TZ)"
FAILURES=0

record() {
  # record <probe> <expectation> <proto> <group> <result>
  printf '{"ts":"%s","probe":"%s","expectation":"%s","protocol":"%s","group":"%s","result":"%s"}\n' \
    "$TS" "$1" "$2" "$3" "$4" "$5" >>"$JSON_OUT"
}

run_probe() {
  # run_probe <name> <expectation-text> <expect-mode> [s_client args...]
  # expect-mode: hybrid | classical | tls12
  local name="$1" expect_text="$2" mode="$3"
  shift 3
  local probe proto group result
  probe="$(probe_group "$ALB_DNS" "$@")"
  proto="${probe%%|*}"; group="${probe##*|}"
  result="FAIL"

  case "$mode" in
    hybrid)
      [[ "$proto" == "TLSv1.3" && "$group" == *"MLKEM"* ]] && result="PASS" ;;
    classical)
      [[ "$proto" == "TLSv1.3" && -n "$group" && "$group" != *"MLKEM"* ]] && result="PASS" ;;
    tls12)
      [[ "$proto" == "TLSv1.2" ]] && result="PASS" ;;
  esac

  record "$name" "$expect_text" "$proto" "$group" "$result"
  if [[ "$result" == "PASS" ]]; then
    ok "$(printf '%-9s proto=%-8s group=%-18s PASS' "$name" "$proto" "${group:-none}")"
  else
    warn "$(printf '%-9s proto=%-8s group=%-18s FAIL (expected: %s)' "$name" "$proto" "${group:-none}" "$expect_text")"
    FAILURES=$((FAILURES + 1))
  fi
}

info "PQ TLS probes against https://$ALB_DNS ($(date -u +%FT%TZ))"
echo

run_probe "POSITIVE" "TLS1.3 + X25519MLKEM768" hybrid \
  -tls1_3 -groups X25519MLKEM768

run_probe "FALLBACK" "TLS1.3 + classical group" classical \
  -tls1_3 -groups X25519:P-256

run_probe "DEFAULT" "TLS1.3 + hybrid (client default)" hybrid \
  -tls1_3

run_probe "TLS12" "TLS1.2 handshake succeeds (classical)" tls12 \
  -tls1_2

echo
if [[ "$FAILURES" -gt 0 ]]; then
  die "$FAILURES probe(s) failed — see $JSON_OUT"
fi
ok "ALL PROBES PASS — results appended to $JSON_OUT"
