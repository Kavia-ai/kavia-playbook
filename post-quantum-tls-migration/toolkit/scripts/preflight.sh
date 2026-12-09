#!/usr/bin/env bash
# Task 1 — preflight: credentials, account guard, tool inventory, PQ policy check.
# Usage: scripts/preflight.sh
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# First run: bootstrap .env
if [[ ! -f "$ENV_FILE" ]]; then
  cp "$TOOLKIT_ROOT/.env.example" "$ENV_FILE"
  warn ".env did not exist — created from .env.example. Review it, then re-run preflight."
  exit 0
fi
load_env

if [[ -z "$GUARD_PROD_ACCOUNTS" ]]; then
  warn "GUARD_PROD_ACCOUNTS is empty in .env — set it to your production account IDs for safety"
fi

mkdir -p "$REPORTS_DIR"
REPORT="$REPORTS_DIR/preflight-$(date -u +%Y%m%dT%H%M%SZ).txt"
exec > >(tee "$REPORT") 2>&1

info "pq-tls-toolkit preflight — $(date -u +%FT%TZ)"
echo "profile=$AWS_PROFILE region=$AWS_REGION policy=$PQ_POLICY"
echo

# --- 1. required commands -----------------------------------------------------
for c in aws curl python3 docker; do require_cmd "$c"; done
ok "required commands present: aws, curl, python3, docker"

# --- 2. credentials / account guard -------------------------------------------
if ! CALLER="$(awsx sts get-caller-identity --query '[Account,Arn]' --output text 2>/dev/null)"; then
  cat >&2 <<EOF

[FAIL] AWS profile '$AWS_PROFILE' has no working credentials.

Configure credentials for the SANDBOX account (never a production account —
set GUARD_PROD_ACCOUNTS in .env to your production account IDs so the scripts
hard-fail against them), then re-run this script:

  Static access keys:   aws configure --profile $AWS_PROFILE
  IAM Identity Center:  aws configure sso --profile $AWS_PROFILE
                        aws sso login --profile $AWS_PROFILE

EOF
  exit 2
fi
ACCOUNT_ID="$(awk '{print $1}' <<<"$CALLER")"
CALLER_ARN="$(awk '{print $2}' <<<"$CALLER")"
for GUARDED in $GUARD_PROD_ACCOUNTS; do
  if [[ "$ACCOUNT_ID" == "$GUARDED" ]]; then
    die "profile '$AWS_PROFILE' resolves to a REAL Kavia account ($ACCOUNT_ID). Point it at the sandbox account."
  fi
done
ok "sandbox account: $ACCOUNT_ID"
ok "caller identity: $CALLER_ARN"
state_set ACCOUNT_ID "$ACCOUNT_ID"

# --- 3. OpenSSL >= 3.5 for probes ----------------------------------------------
ensure_openssl35

# --- 4. client tool inventory ---------------------------------------------------
echo
echo "— client tool inventory (client matrix candidates) —"
printf 'curl:    %s\n' "$(curl -V | head -1)"
printf 'python:  %s | ssl: %s\n' "$(python3 --version 2>&1 | awk '{print $2}')" \
  "$(python3 -c 'import ssl; print(ssl.OPENSSL_VERSION)')"
if command -v node >/dev/null 2>&1; then
  printf 'node:    %s | openssl: %s\n' "$(node --version)" "$(node -p process.versions.openssl)"
else
  warn "node not found — client matrix will skip it"
fi
FOUND_BROWSER=0
for b in google-chrome google-chrome-stable chromium chromium-browser firefox; do
  if command -v "$b" >/dev/null 2>&1; then
    printf 'browser: %s\n' "$("$b" --version 2>/dev/null | head -1)"
    FOUND_BROWSER=1
  fi
done
[[ "$FOUND_BROWSER" == "0" ]] && warn "no browser found — client matrix will skip browser rows"

# --- 5. PQ policy available in region --------------------------------------------
POLICY_FOUND="$(awsx elbv2 describe-ssl-policies --names "$PQ_POLICY" \
  --query 'SslPolicies[0].Name' --output text 2>/dev/null || true)"
[[ "$POLICY_FOUND" == "$PQ_POLICY" ]] \
  || die "policy $PQ_POLICY is not available in $AWS_REGION"
ok "PQ listener policy available in $AWS_REGION: $PQ_POLICY"

echo
ok "PREFLIGHT PASS"
info "report saved: $REPORT"
