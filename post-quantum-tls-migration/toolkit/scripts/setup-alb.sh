#!/usr/bin/env bash
# Task 4 — internet-facing ALB with the hybrid PQ listener policy and a fixed response.
# IMPORTANT: CLI/CloudFormation/CDK-created HTTPS listeners default to
# ELBSecurityPolicy-2016-08 (no PQ). --ssl-policy MUST be set explicitly.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env
guard_not_production >/dev/null

require_state VPC_ID "run scripts/setup-network.sh first"
require_state SUBNET_A_ID "run scripts/setup-network.sh first"
require_state SUBNET_B_ID "run scripts/setup-network.sh first"
require_state SG_ID "run scripts/setup-network.sh first"
require_state CERT_ARN "run scripts/setup-cert.sh first"

ALB_NAME="${ALB_NAME:-pq-tls-sandbox}"
FIXED_ACTION='[{"Type":"fixed-response","FixedResponseConfig":{"StatusCode":"200","ContentType":"text/plain","MessageBody":"pq-sandbox ok"}}]'

# --- ALB (lookup before create) -------------------------------------------------------
ALB_ARN="$(awsx elbv2 describe-load-balancers --names "$ALB_NAME" \
  --query 'LoadBalancers[0].LoadBalancerArn' --output text 2>/dev/null || true)"
if [[ -z "$ALB_ARN" || "$ALB_ARN" == "None" ]]; then
  ALB_ARN="$(awsx elbv2 create-load-balancer --name "$ALB_NAME" \
    --type application --scheme internet-facing --ip-address-type ipv4 \
    --subnets "$SUBNET_A_ID" "$SUBNET_B_ID" --security-groups "$SG_ID" \
    --tags "Key=Project,Value=$TAG_PROJECT" "Key=ManagedBy,Value=pq-tls-toolkit" \
    --query 'LoadBalancers[0].LoadBalancerArn' --output text)"
  ok "created ALB $ALB_NAME"
else
  # A name match alone is not proof of ownership: never modify an ALB this
  # toolkit did not create.
  elb_owned "$ALB_ARN" \
    || die "ALB '$ALB_NAME' exists but is not tagged ManagedBy=pq-tls-toolkit and Project=$TAG_PROJECT. Refusing to modify it. Choose another ALB_NAME in .env."
  ok "reusing ALB $ALB_NAME (ownership tags verified)"
fi
state_set ALB_ARN "$ALB_ARN"

info "waiting for ALB to become active (up to ~6 min)"
ALB_STATE=""
for _ in $(seq 1 36); do
  ALB_STATE="$(awsx elbv2 describe-load-balancers --load-balancer-arns "$ALB_ARN" \
    --query 'LoadBalancers[0].State.Code' --output text)"
  [[ "$ALB_STATE" == "active" ]] && break
  printf '.' >&2
  sleep 10
done
echo >&2
[[ "$ALB_STATE" == "active" ]] || die "ALB still '$ALB_STATE' after 6 min — re-run this script to continue waiting"

ALB_DNS="$(awsx elbv2 describe-load-balancers --load-balancer-arns "$ALB_ARN" \
  --query 'LoadBalancers[0].DNSName' --output text)"
state_set ALB_DNS "$ALB_DNS"
ok "ALB active: $ALB_DNS"

# --- HTTPS :443 listener with explicit PQ policy ----------------------------------------
LISTENER_ARN="$(awsx elbv2 describe-listeners --load-balancer-arn "$ALB_ARN" \
  --query "Listeners[?Port==\`443\`].ListenerArn | [0]" --output text)"
if [[ -z "$LISTENER_ARN" || "$LISTENER_ARN" == "None" ]]; then
  LISTENER_ARN="$(awsx elbv2 create-listener --load-balancer-arn "$ALB_ARN" \
    --protocol HTTPS --port 443 \
    --ssl-policy "$PQ_POLICY" \
    --certificates "CertificateArn=$CERT_ARN" \
    --default-actions "$FIXED_ACTION" \
    --query 'Listeners[0].ListenerArn' --output text)"
  ok "created HTTPS :443 listener (policy $PQ_POLICY)"
else
  awsx elbv2 modify-listener --listener-arn "$LISTENER_ARN" \
    --protocol HTTPS --port 443 \
    --ssl-policy "$PQ_POLICY" \
    --certificates "CertificateArn=$CERT_ARN" \
    --default-actions "$FIXED_ACTION" >/dev/null
  ok "updated existing :443 listener (policy $PQ_POLICY)"
fi
state_set LISTENER_ARN "$LISTENER_ARN"

# --- assertions ---------------------------------------------------------------------------
echo
info "verifying listener policy"
APPLIED_POLICY="$(awsx elbv2 describe-listeners --listener-arns "$LISTENER_ARN" \
  --query 'Listeners[0].SslPolicy' --output text)"
[[ "$APPLIED_POLICY" == "$PQ_POLICY" ]] \
  || die "listener policy is $APPLIED_POLICY, expected $PQ_POLICY"
ok "listener SslPolicy = $APPLIED_POLICY"

info "waiting for DNS propagation of $ALB_DNS"
for _ in $(seq 1 30); do
  getent hosts "$ALB_DNS" >/dev/null 2>&1 && break
  sleep 2
done
getent hosts "$ALB_DNS" >/dev/null 2>&1 || warn "DNS not resolving yet — the checks below may fail; retry in a minute"

info "HTTPS fixed-response check"
BODY="$(curl -sk --max-time 15 "https://$ALB_DNS/" || true)"
[[ "$BODY" == "pq-sandbox ok" ]] \
  || die "expected body 'pq-sandbox ok', got: '${BODY:-<no response>}'"
ok "curl https://$ALB_DNS/ -> 200 'pq-sandbox ok'"

info "TLS 1.3 probe (OpenSSL 3.5+ default groups — expect hybrid)"
PROBE="$(probe_group "$ALB_DNS" -tls1_3)"
PROTO="${PROBE%%|*}"; GROUP="${PROBE##*|}"
[[ "$PROTO" == "TLSv1.3" ]] || die "expected TLSv1.3, probe result: $PROBE"
ok "negotiated: protocol=$PROTO group=${GROUP:-<none reported>}"
[[ "$GROUP" == *"MLKEM"* ]] \
  && ok "hybrid post-quantum key exchange confirmed by default client" \
  || warn "default client negotiated classical group '$GROUP' — verify-tls.sh will investigate"

echo
ok "ALB READY"
printf '  ALB_DNS=%s\n  ALB_ARN=%s\n  LISTENER_ARN=%s\n' "$ALB_DNS" "$ALB_ARN" "$LISTENER_ARN"
