#!/usr/bin/env bash
# Task 2 — network baseline: VPC, 2 public subnets, IGW, route table, security group.
# Idempotent: existing resources (matched by Project tag / name) are reused.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env
guard_not_production >/dev/null

info "network baseline in $AWS_REGION (profile $AWS_PROFILE)"

# --- AZs ------------------------------------------------------------------------
AZS_RAW="$(awsx ec2 describe-availability-zones \
  --query 'AvailabilityZones[?State==`available`].ZoneName' --output text)"
AZ_A="$(cut -f1 <<<"$AZS_RAW")"
AZ_B="$(cut -f2 <<<"$AZS_RAW")"
[[ -n "$AZ_A" && -n "$AZ_B" ]] || die "need at least 2 AZs in $AWS_REGION"
info "AZs: $AZ_A, $AZ_B"

# --- VPC ------------------------------------------------------------------------
VPC_ID="$(awsx ec2 describe-vpcs \
  --filters "Name=tag:Project,Values=$TAG_PROJECT" "Name=cidr,Values=$VPC_CIDR" \
  --query 'Vpcs[0].VpcId' --output text)"
if [[ -z "$VPC_ID" || "$VPC_ID" == "None" ]]; then
  VPC_ID="$(awsx ec2 create-vpc --cidr-block "$VPC_CIDR" \
    --tag-specifications "$(ec2_tag_spec vpc)" \
    --query 'Vpc.VpcId' --output text)"
  ok "created VPC $VPC_ID ($VPC_CIDR)"
else
  ok "reusing VPC $VPC_ID"
fi
awsx ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-hostnames
state_set VPC_ID "$VPC_ID"

# --- subnets --------------------------------------------------------------------
create_or_get_subnet() {
  # NOTE: log to stderr — stdout is captured by the caller's command substitution.
  local cidr="$1" az="$2" sid
  sid="$(awsx ec2 describe-subnets \
    --filters "Name=vpc-id,Values=$VPC_ID" "Name=cidr,Values=$cidr" \
    --query 'Subnets[0].SubnetId' --output text)"
  if [[ -z "$sid" || "$sid" == "None" ]]; then
    sid="$(awsx ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$cidr" \
      --availability-zone "$az" --tag-specifications "$(ec2_tag_spec subnet)" \
      --query 'Subnet.SubnetId' --output text)"
    ok "created subnet $sid ($cidr, $az)" >&2
  else
    ok "reusing subnet $sid ($cidr)" >&2
  fi
  awsx ec2 modify-subnet-attribute --subnet-id "$sid" --map-public-ip-on-launch
  printf '%s' "$sid"
}

SUBNET_A_ID="$(create_or_get_subnet "$SUBNET_A_CIDR" "$AZ_A")"
SUBNET_B_ID="$(create_or_get_subnet "$SUBNET_B_CIDR" "$AZ_B")"
state_set SUBNET_A_ID "$SUBNET_A_ID"
state_set SUBNET_B_ID "$SUBNET_B_ID"

# --- internet gateway -------------------------------------------------------------
IGW_ID="$(awsx ec2 describe-internet-gateways \
  --filters "Name=tag:Project,Values=$TAG_PROJECT" \
  --query 'InternetGateways[0].InternetGatewayId' --output text)"
if [[ -z "$IGW_ID" || "$IGW_ID" == "None" ]]; then
  IGW_ID="$(awsx ec2 create-internet-gateway \
    --tag-specifications "$(ec2_tag_spec internet-gateway)" \
    --query 'InternetGateway.InternetGatewayId' --output text)"
  ok "created IGW $IGW_ID"
else
  ok "reusing IGW $IGW_ID"
fi
ATTACHED="$(awsx ec2 describe-internet-gateways --internet-gateway-ids "$IGW_ID" \
  --query "InternetGateways[0].Attachments[?VpcId=='$VPC_ID'].VpcId" --output text)"
if [[ -z "$ATTACHED" ]]; then
  awsx ec2 attach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID"
  ok "attached $IGW_ID to $VPC_ID"
fi
state_set IGW_ID "$IGW_ID"

# --- route table --------------------------------------------------------------------
RTB_ID="$(awsx ec2 describe-route-tables \
  --filters "Name=tag:Project,Values=$TAG_PROJECT" "Name=vpc-id,Values=$VPC_ID" \
  --query 'RouteTables[0].RouteTableId' --output text)"
if [[ -z "$RTB_ID" || "$RTB_ID" == "None" ]]; then
  RTB_ID="$(awsx ec2 create-route-table --vpc-id "$VPC_ID" \
    --tag-specifications "$(ec2_tag_spec route-table)" \
    --query 'RouteTable.RouteTableId' --output text)"
  ok "created route table $RTB_ID"
else
  ok "reusing route table $RTB_ID"
fi
ROUTE_EXISTS="$(awsx ec2 describe-route-tables --route-table-ids "$RTB_ID" \
  --query "RouteTables[0].Routes[?DestinationCidrBlock=='0.0.0.0/0'].GatewayId" --output text)"
if [[ "$ROUTE_EXISTS" != "$IGW_ID" ]]; then
  awsx ec2 create-route --route-table-id "$RTB_ID" \
    --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID" >/dev/null
  ok "added default route 0.0.0.0/0 -> $IGW_ID"
fi
for SID in "$SUBNET_A_ID" "$SUBNET_B_ID"; do
  ASSOC="$(awsx ec2 describe-route-tables --route-table-ids "$RTB_ID" \
    --query "RouteTables[0].Associations[?SubnetId=='$SID'].SubnetId" --output text)"
  if [[ -z "$ASSOC" ]]; then
    awsx ec2 associate-route-table --route-table-id "$RTB_ID" --subnet-id "$SID" >/dev/null
    ok "associated $SID with $RTB_ID"
  fi
done
state_set RTB_ID "$RTB_ID"

# --- security group -------------------------------------------------------------------
SG_ID="$(awsx ec2 describe-security-groups \
  --filters "Name=group-name,Values=${SG_NAME:-pq-tls-sandbox-alb}" "Name=vpc-id,Values=$VPC_ID" \
  --query 'SecurityGroups[0].GroupId' --output text)"
if [[ -z "$SG_ID" || "$SG_ID" == "None" ]]; then
  SG_ID="$(awsx ec2 create-security-group \
    --group-name "${SG_NAME:-pq-tls-sandbox-alb}" \
    --description "pq-tls-sandbox: inbound 443 only (SANDBOX)" \
    --vpc-id "$VPC_ID" --tag-specifications "$(ec2_tag_spec security-group)" \
    --query 'GroupId' --output text)"
  ok "created security group $SG_ID"
else
  ok "reusing security group $SG_ID"
fi
RULE_EXISTS="$(awsx ec2 describe-security-groups --group-ids "$SG_ID" \
  --query "SecurityGroups[0].IpPermissions[?FromPort==\`443\` && ToPort==\`443\` && IpProtocol=='tcp'].FromPort" \
  --output text)"
if [[ -z "$RULE_EXISTS" ]]; then
  awsx ec2 authorize-security-group-ingress --group-id "$SG_ID" \
    --ip-permissions 'IpProtocol=tcp,FromPort=443,ToPort=443,IpRanges=[{CidrIp=0.0.0.0/0,Description="HTTPS from anywhere (sandbox experiment)"}]' >/dev/null
  ok "opened tcp/443 from 0.0.0.0/0 on $SG_ID (sandbox-only rule)"
fi
state_set SG_ID "$SG_ID"

# --- assertions -------------------------------------------------------------------------
echo
info "verifying network baseline"
ROUTE_CHECK="$(awsx ec2 describe-route-tables --route-table-ids "$RTB_ID" \
  --query "RouteTables[0].Routes[?DestinationCidrBlock=='0.0.0.0/0' && GatewayId=='$IGW_ID'].GatewayId" \
  --output text)"
[[ "$ROUTE_CHECK" == "$IGW_ID" ]] || die "route table missing default route to IGW"
for SID in "$SUBNET_A_ID" "$SUBNET_B_ID"; do
  PUB="$(awsx ec2 describe-subnets --subnet-ids "$SID" \
    --query 'Subnets[0].MapPublicIpOnLaunch' --output text)"
  [[ "$PUB" == "True" ]] || die "subnet $SID does not auto-assign public IPs"
done
ok "routes and public subnets verified"

echo
ok "NETWORK READY"
printf '  VPC_ID=%s\n  SUBNET_A_ID=%s (%s)\n  SUBNET_B_ID=%s (%s)\n  IGW_ID=%s\n  RTB_ID=%s\n  SG_ID=%s\n' \
  "$VPC_ID" "$SUBNET_A_ID" "$AZ_A" "$SUBNET_B_ID" "$AZ_B" "$IGW_ID" "$RTB_ID" "$SG_ID"
