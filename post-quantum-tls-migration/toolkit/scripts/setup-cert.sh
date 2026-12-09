#!/usr/bin/env bash
# Task 3 — self-signed certificate imported into ACM.
# Rationale: ACM cannot issue public certs for the ALB's default *.elb.amazonaws.com
# name, and this experiment deliberately uses no custom domain. Verification asserts
# on the negotiated key-exchange group, not on chain validity.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env
guard_not_production >/dev/null

CERT_CN="${CERT_CN:-pq-sandbox.test}"
KEY_FILE="$CONFIG_DIR/pq-sandbox.key"
CRT_FILE="$CONFIG_DIR/pq-sandbox.crt"

# --- already imported? ------------------------------------------------------------
if [[ -n "${CERT_ARN:-}" ]]; then
  if awsx acm describe-certificate --certificate-arn "$CERT_ARN" \
      --query 'Certificate.CertificateArn' --output text >/dev/null 2>&1; then
    ok "certificate already imported: $CERT_ARN"
    exit 0
  fi
  warn "recorded CERT_ARN no longer resolves — re-importing"
fi

# --- generate self-signed cert -----------------------------------------------------
if [[ ! -s "$KEY_FILE" || ! -s "$CRT_FILE" ]]; then
  info "generating RSA-2048 self-signed certificate (CN=$CERT_CN, 825 days)"
  openssl req -x509 -newkey rsa:2048 -nodes \
    -keyout "$KEY_FILE" -out "$CRT_FILE" -days 825 \
    -subj "/CN=$CERT_CN" \
    -addext "subjectAltName=DNS:$CERT_CN" 2>/dev/null
  chmod 600 "$KEY_FILE" "$CRT_FILE"
  ok "generated $CRT_FILE"
else
  ok "reusing existing $CRT_FILE"
fi

# --- import into ACM -----------------------------------------------------------------
CERT_ARN="$(awsx acm import-certificate \
  --certificate "fileb://$CRT_FILE" \
  --private-key "fileb://$KEY_FILE" \
  --tags "Key=Project,Value=$TAG_PROJECT" "Key=ManagedBy,Value=pq-tls-toolkit" \
  --query 'CertificateArn' --output text)"
state_set CERT_ARN "$CERT_ARN"
ok "imported into ACM: $CERT_ARN"

# --- verify ---------------------------------------------------------------------------
STATUS="$(awsx acm describe-certificate --certificate-arn "$CERT_ARN" \
  --query 'Certificate.Status' --output text)"
[[ "$STATUS" == "ISSUED" ]] || die "imported certificate status is $STATUS (expected ISSUED)"
ok "ACM certificate status: ISSUED"

echo
ok "CERT READY"
printf '  CERT_ARN=%s\n' "$CERT_ARN"
