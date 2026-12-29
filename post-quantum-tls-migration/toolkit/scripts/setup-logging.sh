#!/usr/bin/env bash
# Task 5 — ALB connection logging to S3.
# Usage: scripts/setup-logging.sh [--verify]
#   (default)  create bucket + policy, enable connection logs, verify attributes
#   --verify   additionally send 20 connections and poll S3 up to ~10 min for the
#              first conn_log file, then print a real entry (needs delivery lag)
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env
guard_not_production >/dev/null

require_state ACCOUNT_ID "run scripts/preflight.sh first"
require_state ALB_ARN "run scripts/setup-alb.sh first"
require_state ALB_DNS "run scripts/setup-alb.sh first"

LOG_BUCKET="${LOG_BUCKET:-pq-tls-conn-logs-$ACCOUNT_ID}"
LOG_PREFIX="${LOG_PREFIX:-conn}"

# --- bucket -----------------------------------------------------------------------------
# This script rewrites the bucket policy and lifecycle rules, and teardown empties
# the bucket. Only ever do that to a bucket this toolkit created and tagged.
if awsx s3api head-bucket --bucket "$LOG_BUCKET" >/dev/null 2>&1; then
  bucket_owned "$LOG_BUCKET" \
    || die "bucket '$LOG_BUCKET' exists but is not tagged ManagedBy=pq-tls-toolkit and Project=$TAG_PROJECT. Refusing to modify it. Set a different LOG_BUCKET in .env."
  ok "reusing bucket $LOG_BUCKET (ownership tags verified)"
else
  if [[ "$AWS_REGION" == "us-east-1" ]]; then
    awsx s3api create-bucket --bucket "$LOG_BUCKET" >/dev/null
  else
    awsx s3api create-bucket --bucket "$LOG_BUCKET" \
      --create-bucket-configuration "LocationConstraint=$AWS_REGION" >/dev/null
  fi
  awsx s3api put-bucket-tagging --bucket "$LOG_BUCKET" --tagging \
    "TagSet=[{Key=Project,Value=$TAG_PROJECT},{Key=ManagedBy,Value=pq-tls-toolkit}]"
  ok "created and tagged bucket $LOG_BUCKET"
fi
state_set LOG_BUCKET "$LOG_BUCKET"

awsx s3api put-public-access-block --bucket "$LOG_BUCKET" \
  --public-access-block-configuration \
  'BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true'

# --- bucket policy for the ELB log-delivery service principal -----------------------------
POLICY_FILE="$(mktemp)"
cat >"$POLICY_FILE" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ALBConnectionLogDelivery",
      "Effect": "Allow",
      "Principal": { "Service": "logdelivery.elasticloadbalancing.amazonaws.com" },
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::$LOG_BUCKET/$LOG_PREFIX/AWSLogs/$ACCOUNT_ID/*",
      "Condition": {
        "StringEquals": { "aws:SourceAccount": "$ACCOUNT_ID" },
        "ArnLike": { "aws:SourceArn": "arn:aws:elasticloadbalancing:$AWS_REGION:$ACCOUNT_ID:loadbalancer/app/*" }
      }
    },
    {
      "Sid": "ALBConnectionLogAclCheck",
      "Effect": "Allow",
      "Principal": { "Service": "logdelivery.elasticloadbalancing.amazonaws.com" },
      "Action": "s3:GetBucketAcl",
      "Resource": "arn:aws:s3:::$LOG_BUCKET",
      "Condition": { "StringEquals": { "aws:SourceAccount": "$ACCOUNT_ID" } }
    }
  ]
}
EOF
awsx s3api put-bucket-policy --bucket "$LOG_BUCKET" --policy "file://$POLICY_FILE"
rm -f "$POLICY_FILE"
ok "bucket policy applied (logdelivery.elasticloadbalancing.amazonaws.com, SourceAccount=$ACCOUNT_ID)"

# --- 7-day lifecycle expiry ---------------------------------------------------------------
awsx s3api put-bucket-lifecycle-configuration --bucket "$LOG_BUCKET" \
  --lifecycle-configuration '{"Rules":[{"ID":"expire-7d","Status":"Enabled","Filter":{"Prefix":""},"Expiration":{"Days":7}}]}'
ok "lifecycle rule: objects expire after 7 days"

# --- enable connection logs on the ALB ------------------------------------------------------
awsx elbv2 modify-load-balancer-attributes --load-balancer-arn "$ALB_ARN" \
  --attributes \
    Key=connection_logs.s3.enabled,Value=true \
    Key=connection_logs.s3.bucket,Value="$LOG_BUCKET" \
    Key=connection_logs.s3.prefix,Value="$LOG_PREFIX" >/dev/null
ok "connection logs enabled on ALB -> s3://$LOG_BUCKET/$LOG_PREFIX/"

# --- verify attributes ----------------------------------------------------------------------
ATTRS="$(awsx elbv2 describe-load-balancer-attributes --load-balancer-arn "$ALB_ARN" \
  --query "Attributes[?starts_with(Key,'connection_logs')].[Key,Value]" --output text)"
grep -q "connection_logs.s3.enabled.*true" <<<"$ATTRS" \
  || die "connection_logs.s3.enabled is not true: $ATTRS"
grep -q "connection_logs.s3.bucket.*$LOG_BUCKET" <<<"$ATTRS" \
  || die "connection_logs.s3.bucket mismatch: $ATTRS"
ok "describe-load-balancer-attributes confirms connection logging"

# --- optional end-to-end verification ----------------------------------------------------------
if [[ "${1:-}" == "--verify" ]]; then
  info "sending 20 TLS connections to $ALB_DNS"
  for i in $(seq 1 20); do
    probe_group "$ALB_DNS" -tls1_3 >/dev/null || true
    printf '.' >&2
  done
  echo >&2

  info "polling S3 for the first conn_log file (delivery can take ~10 minutes)"
  DEADLINE=$(( $(date +%s) + 600 ))
  KEY=""
  while [[ "$(date +%s)" -lt "$DEADLINE" ]]; do
    KEY="$(awsx s3api list-objects-v2 --bucket "$LOG_BUCKET" \
      --prefix "$LOG_PREFIX/AWSLogs/" \
      --query 'Contents[?contains(Key, `conn_log_`)].Key | [0]' --output text 2>/dev/null || true)"
    [[ -n "$KEY" && "$KEY" != "None" ]] && break
    sleep 20
  done
  [[ -n "$KEY" && "$KEY" != "None" ]] \
    || die "no conn_log objects appeared in s3://$LOG_BUCKET/$LOG_PREFIX/AWSLogs/ within 10 minutes"

  TMPLOG="$(mktemp)"
  awsx s3 cp "s3://$LOG_BUCKET/$KEY" "$TMPLOG" >/dev/null
  ENTRY="$(gzip -dc "$TMPLOG" | head -1)"
  rm -f "$TMPLOG"
  FIELD13="$(awk '{print $13}' <<<"$ENTRY")"
  [[ -n "$FIELD13" && "$FIELD13" != "-" ]] \
    || die "first log entry has empty tls_keyexchange (field 13): $ENTRY"

  echo
  ok "FIRST CONNECTION-LOG ENTRY"
  echo "  $ENTRY"
  ok "tls_keyexchange (field 13) = $FIELD13"
fi

echo
ok "LOGGING READY"
printf '  LOG_BUCKET=%s\n  LOG_PREFIX=%s\n' "$LOG_BUCKET" "$LOG_PREFIX"
