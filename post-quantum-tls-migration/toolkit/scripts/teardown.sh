#!/usr/bin/env bash
# Task 10 — teardown: delete every resource tagged Project=$TAG_PROJECT.
# Usage: scripts/teardown.sh [--dry-run]
# Does NOT touch the toolkit, reports, or anything outside the sandbox account.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env
guard_not_production >/dev/null

DRY_RUN=0
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=1

LOG_BUCKET="${LOG_BUCKET:-}"
[[ -z "$LOG_BUCKET" && -n "${ACCOUNT_ID:-}" ]] && LOG_BUCKET="pq-tls-conn-logs-$ACCOUNT_ID"
LOG_BUCKET="${LOG_BUCKET:-pq-tls-conn-logs-unknown}"

run() {
  if [[ "$DRY_RUN" == "1" ]]; then
    info "DRY-RUN: would run: aws $*"
  else
    awsx "$@"
  fi
}

info "teardown target account: $(guard_not_production) region: $AWS_REGION"
[[ "$DRY_RUN" == "1" ]] && warn "DRY-RUN mode — nothing will be deleted"

# --- listener + ALB ----------------------------------------------------------------------
if [[ -n "${LISTENER_ARN:-}" ]]; then
  info "deleting listener $LISTENER_ARN"
  run elbv2 delete-listener --listener-arn "$LISTENER_ARN" || warn "listener delete failed (already gone?)"
fi
if [[ -n "${ALB_ARN:-}" ]]; then
  info "deleting ALB $ALB_ARN"
  run elbv2 delete-load-balancer --load-balancer-arn "$ALB_ARN" || warn "ALB delete failed"
  if [[ "$DRY_RUN" == "0" ]]; then
    awsx elbv2 wait load-balancers-deleted --load-balancer-arns "$ALB_ARN" 2>/dev/null || sleep 30
  fi
fi

# --- ACM certificate -----------------------------------------------------------------------
if [[ -n "${CERT_ARN:-}" ]]; then
  info "deleting ACM certificate $CERT_ARN"
  run acm delete-certificate --certificate-arn "$CERT_ARN" || warn "cert delete failed (in use? retry after ALB deletion)"
fi

# --- log bucket ------------------------------------------------------------------------------
if awsx s3api head-bucket --bucket "$LOG_BUCKET" >/dev/null 2>&1; then
  info "emptying and deleting bucket $LOG_BUCKET"
  if [[ "$DRY_RUN" == "0" ]]; then
    awsx s3 rm "s3://$LOG_BUCKET" --recursive >/dev/null || true
    awsx s3api delete-bucket --bucket "$LOG_BUCKET" || warn "bucket delete failed"
  else
    info "DRY-RUN: would empty and delete s3://$LOG_BUCKET"
  fi
fi

# --- security group (retry: ALB ENIs linger) ----------------------------------------------------
if [[ -n "${SG_ID:-}" ]]; then
  info "deleting security group $SG_ID"
  if [[ "$DRY_RUN" == "0" ]]; then
    for _ in $(seq 1 6); do
      awsx ec2 delete-security-group --group-id "$SG_ID" 2>/dev/null && break
      sleep 10
    done || warn "SG delete failed after retries"
  else
    info "DRY-RUN: would delete SG $SG_ID"
  fi
fi

# --- subnets, route table, IGW, VPC ---------------------------------------------------------------
for SID in "${SUBNET_A_ID:-}" "${SUBNET_B_ID:-}"; do
  [[ -n "$SID" ]] || continue
  info "deleting subnet $SID"
  run ec2 delete-subnet --subnet-id "$SID" || warn "subnet $SID delete failed"
done

if [[ -n "${RTB_ID:-}" ]]; then
  info "deleting route table $RTB_ID"
  run ec2 delete-route-table --route-table-id "$RTB_ID" || warn "route table delete failed"
fi

if [[ -n "${IGW_ID:-}" && -n "${VPC_ID:-}" ]]; then
  info "detaching + deleting IGW $IGW_ID"
  run ec2 detach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID" || warn "IGW detach failed"
  run ec2 delete-internet-gateway --internet-gateway-id "$IGW_ID" || warn "IGW delete failed"
fi

if [[ -n "${VPC_ID:-}" ]]; then
  info "deleting VPC $VPC_ID"
  run ec2 delete-vpc --vpc-id "$VPC_ID" || warn "VPC delete failed"
fi

# --- final assertion ------------------------------------------------------------------------------
echo
if [[ "$DRY_RUN" == "0" ]]; then
  info "verifying no tagged resources remain"
  sleep 5
  REMAINING="$(awsx resourcegroupstaggingapi get-resources \
    --tag-filters "Key=Project,Values=$TAG_PROJECT" \
    --query 'ResourceTagMappingList[*].ResourceARN' --output text 2>/dev/null || true)"
  ALB_LEFT="$(awsx elbv2 describe-load-balancers --names "${ALB_NAME:-pq-tls-sandbox}" \
    --query 'LoadBalancers[0].LoadBalancerArn' --output text 2>/dev/null || true)"
  if [[ -n "$REMAINING" && "$REMAINING" != "None" ]] || [[ -n "$ALB_LEFT" && "$ALB_LEFT" != "None" ]]; then
    warn "some resources still report the tag (eventual consistency or leftovers):"
    [[ -n "$REMAINING" && "$REMAINING" != "None" ]] && echo "$REMAINING" | tr '\t' '\n' >&2
    [[ -n "$ALB_LEFT" && "$ALB_LEFT" != "None" ]] && echo "$ALB_LEFT" >&2
    warn "re-run teardown in a minute if these persist"
  else
    ok "no tagged resources remain"
  fi
  # clear state
  for k in VPC_ID SUBNET_A_ID SUBNET_B_ID IGW_ID RTB_ID SG_ID CERT_ARN ALB_ARN ALB_DNS LISTENER_ARN; do
    state_set "$k" ""
  done
  ok "state cleared (ACCOUNT_ID and LOG_BUCKET kept for reference)"
  info "note: last connection-log files may still have been in flight at deletion time (~5 min delivery lag) — acceptable"
else
  info "DRY-RUN complete — resources that would be deleted:"
  env | grep -E '^(VPC_ID|SUBNET_A_ID|SUBNET_B_ID|IGW_ID|RTB_ID|SG_ID|CERT_ARN|ALB_ARN|ALB_DNS|LISTENER_ARN|LOG_BUCKET)=' || true
fi

ok "TEARDOWN DONE"
