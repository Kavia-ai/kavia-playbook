#!/usr/bin/env bash
# Task 10 — teardown: delete the sandbox resources recorded in config/state.env.
# Usage: scripts/teardown.sh [--dry-run]
#
# Deletion is driven by state.env, and every root resource (ALB, ACM certificate,
# log bucket, VPC) is checked first: it is deleted only if it carries
# ManagedBy=pq-tls-toolkit and Project=$TAG_PROJECT. Anything else is skipped with a
# warning. The final check lists any resource that still carries the Project tag.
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
if [[ -n "${ALB_ARN:-}" ]]; then
  if elb_owned "$ALB_ARN"; then
    if [[ -n "${LISTENER_ARN:-}" ]]; then
      info "deleting listener $LISTENER_ARN"
      run elbv2 delete-listener --listener-arn "$LISTENER_ARN" || warn "listener delete failed (already gone?)"
    fi
    info "deleting ALB $ALB_ARN"
    run elbv2 delete-load-balancer --load-balancer-arn "$ALB_ARN" || warn "ALB delete failed"
    if [[ "$DRY_RUN" == "0" ]]; then
      awsx elbv2 wait load-balancers-deleted --load-balancer-arns "$ALB_ARN" 2>/dev/null || sleep 30
    fi
  else
    warn "skipping ALB $ALB_ARN: not found, or not tagged ManagedBy=pq-tls-toolkit and Project=$TAG_PROJECT"
  fi
fi

# --- ACM certificate -----------------------------------------------------------------------
if [[ -n "${CERT_ARN:-}" ]]; then
  if acm_owned "$CERT_ARN"; then
    info "deleting ACM certificate $CERT_ARN"
    run acm delete-certificate --certificate-arn "$CERT_ARN" || warn "cert delete failed (in use? retry after ALB deletion)"
  else
    warn "skipping certificate $CERT_ARN: not found, or not tagged as owned by this toolkit"
  fi
fi

# --- log bucket ------------------------------------------------------------------------------
if awsx s3api head-bucket --bucket "$LOG_BUCKET" >/dev/null 2>&1; then
  if bucket_owned "$LOG_BUCKET"; then
    info "emptying and deleting bucket $LOG_BUCKET"
    if [[ "$DRY_RUN" == "0" ]]; then
      awsx s3 rm "s3://$LOG_BUCKET" --recursive >/dev/null || true
      awsx s3api delete-bucket --bucket "$LOG_BUCKET" || warn "bucket delete failed"
    else
      info "DRY-RUN: would empty and delete s3://$LOG_BUCKET"
    fi
  else
    warn "skipping bucket $LOG_BUCKET: it is not tagged ManagedBy=pq-tls-toolkit and Project=$TAG_PROJECT, so it was not created by this toolkit"
  fi
fi

# --- network: security group, subnets, route table, IGW, VPC ---------------------------------------
# Everything below lives inside the VPC, so the VPC's ownership tags gate the whole group.
NETWORK_OWNED=0
if [[ -n "${VPC_ID:-}" ]]; then
  if ec2_owned "$VPC_ID"; then
    NETWORK_OWNED=1
  else
    warn "skipping network teardown: VPC $VPC_ID not found, or not tagged ManagedBy=pq-tls-toolkit and Project=$TAG_PROJECT"
  fi
fi

if [[ "$NETWORK_OWNED" == "1" ]]; then
  # Security group (retry: ALB network interfaces linger after the ALB is deleted).
  if [[ -n "${SG_ID:-}" ]]; then
    info "deleting security group $SG_ID"
    if [[ "$DRY_RUN" == "0" ]]; then
      SG_DELETED=0
      for _ in $(seq 1 6); do
        if awsx ec2 delete-security-group --group-id "$SG_ID" 2>/dev/null; then
          SG_DELETED=1
          break
        fi
        sleep 10
      done
      [[ "$SG_DELETED" == "1" ]] || warn "SG $SG_ID delete failed after retries — delete it manually or re-run teardown"
    else
      info "DRY-RUN: would delete SG $SG_ID"
    fi
  fi

  for SID in "${SUBNET_A_ID:-}" "${SUBNET_B_ID:-}"; do
    [[ -n "$SID" ]] || continue
    info "deleting subnet $SID"
    run ec2 delete-subnet --subnet-id "$SID" || warn "subnet $SID delete failed"
  done

  if [[ -n "${RTB_ID:-}" ]]; then
    info "deleting route table $RTB_ID"
    run ec2 delete-route-table --route-table-id "$RTB_ID" || warn "route table delete failed"
  fi

  if [[ -n "${IGW_ID:-}" ]]; then
    info "detaching + deleting IGW $IGW_ID"
    run ec2 detach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID" || warn "IGW detach failed"
    run ec2 delete-internet-gateway --internet-gateway-id "$IGW_ID" || warn "IGW delete failed"
  fi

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
  if [[ -n "$REMAINING" && "$REMAINING" != "None" ]]; then
    warn "some resources still carry Project=$TAG_PROJECT (eventual consistency or leftovers):"
    echo "$REMAINING" | tr '\t' '\n' >&2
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
