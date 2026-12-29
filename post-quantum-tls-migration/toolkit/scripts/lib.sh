#!/usr/bin/env bash
# Shared helpers for the pq-tls-toolkit scripts. Source this; do not run directly.

TOOLKIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="$TOOLKIT_ROOT/config"
STATE_FILE="$CONFIG_DIR/state.env"
ENV_FILE="$TOOLKIT_ROOT/.env"
REPORTS_DIR="$TOOLKIT_ROOT/reports"
OSSL35_IMAGE="pq-tls/openssl35:local"

# ---- logging ---------------------------------------------------------------
if [[ -t 1 ]]; then
  C_GREEN=$'\033[32m'; C_RED=$'\033[31m'; C_YELLOW=$'\033[33m'; C_BLUE=$'\033[34m'; C_RESET=$'\033[0m'
else
  C_GREEN=""; C_RED=""; C_YELLOW=""; C_BLUE=""; C_RESET=""
fi
info() { printf '%s[INFO]%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%s[WARN]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
die()  { printf '%s[FAIL]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

require_cmd() { command -v "$1" >/dev/null 2>&1 || die "required command not found: $1"; }

# ---- env / state -----------------------------------------------------------
load_env() {
  [[ -f "$ENV_FILE" ]] || die ".env missing — copy .env.example to .env and adjust (see README.md)"
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  : "${AWS_PROFILE:?set AWS_PROFILE in .env}"
  : "${AWS_REGION:?set AWS_REGION in .env}"
  : "${TAG_PROJECT:=pq-tls-sandbox}"
  : "${PQ_POLICY:=ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09}"
  : "${GUARD_PROD_ACCOUNTS:=}"
  export AWS_PROFILE AWS_REGION AWS_PAGER=""
  # shellcheck disable=SC1090
  [[ -f "$STATE_FILE" ]] && source "$STATE_FILE"
}

state_set() {
  # Upsert KEY=VALUE in config/state.env
  local key="$1" val="$2" tmp
  touch "$STATE_FILE"
  tmp="$(mktemp)"
  grep -v -E "^${key}=" "$STATE_FILE" >"$tmp" 2>/dev/null || true
  printf '%s=%q\n' "$key" "$val" >>"$tmp"
  mv "$tmp" "$STATE_FILE"
}

require_state() {
  # require_state VARNAME "hint" — die if a state variable is unset
  local name="$1" hint="${2:-}"
  [[ -n "${!name:-}" ]] || die "state $name is not set — $hint"
}

awsx() { aws --profile "$AWS_PROFILE" --region "$AWS_REGION" "$@"; }

require_guard_config() {
  # Fail closed: an empty guard list would make the production guard a no-op.
  if [[ -z "${GUARD_PROD_ACCOUNTS// /}" && "${ALLOW_EMPTY_GUARD:-0}" != "1" ]]; then
    die "GUARD_PROD_ACCOUNTS is empty. Set it in .env to your production account IDs so these scripts refuse to run there. Set ALLOW_EMPTY_GUARD=1 only if this credential can never reach a production account."
  fi
}

guard_not_production() {
  # Hard-stop if the configured profile resolves to any guarded production account.
  local acct guarded
  require_guard_config
  acct="$(awsx sts get-caller-identity --query Account --output text 2>/dev/null)" \
    || die "cannot resolve caller identity for profile '$AWS_PROFILE' — run scripts/preflight.sh first"
  for guarded in $GUARD_PROD_ACCOUNTS; do
    [[ "$acct" == "$guarded" ]] \
      && die "profile '$AWS_PROFILE' points at a guarded production account ($acct) — aborting"
  done
  printf '%s' "$acct"
}

# ---- ownership checks --------------------------------------------------------
# The toolkit only reuses, modifies or deletes resources that carry both
# ManagedBy=pq-tls-toolkit and Project=$TAG_PROJECT. Each helper reads
# tab-separated Key/Value lines (aws --output text) on stdin.
owned_by_toolkit() {
  awk -F'\t' -v proj="$TAG_PROJECT" '
    $1 == "ManagedBy" && $2 == "pq-tls-toolkit" { m = 1 }
    $1 == "Project" && $2 == proj { p = 1 }
    END { exit !(m && p) }'
}

elb_owned() {
  # elb_owned <arn> → success only if the load balancer carries the ownership tags
  awsx elbv2 describe-tags --resource-arns "$1" \
    --query 'TagDescriptions[0].Tags[].[Key,Value]' --output text 2>/dev/null | owned_by_toolkit
}

bucket_owned() {
  awsx s3api get-bucket-tagging --bucket "$1" \
    --query 'TagSet[].[Key,Value]' --output text 2>/dev/null | owned_by_toolkit
}

ec2_owned() {
  awsx ec2 describe-tags --filters "Name=resource-id,Values=$1" \
    --query 'Tags[].[Key,Value]' --output text 2>/dev/null | owned_by_toolkit
}

acm_owned() {
  awsx acm list-tags-for-certificate --certificate-arn "$1" \
    --query 'Tags[].[Key,Value]' --output text 2>/dev/null | owned_by_toolkit
}

ec2_tag_spec() {
  printf 'ResourceType=%s,Tags=[{Key=Project,Value=%s},{Key=ManagedBy,Value=pq-tls-toolkit}]' \
    "$1" "$TAG_PROJECT"
}

# ---- OpenSSL 3.5+ runner ----------------------------------------------------
version_ge() {
  # version_ge A B → success if A >= B, comparing major.minor
  local a1 a2 b1 b2
  a1="${1%%.*}"; a2="${1#*.}"; a2="${a2%%.*}"
  b1="${2%%.*}"; b2="${2#*.}"; b2="${b2%%.*}"
  (( a1 > b1 )) && return 0
  (( a1 < b1 )) && return 1
  (( a2 >= b2 ))
}

system_openssl_version() {
  openssl version 2>/dev/null | sed -E 's/^OpenSSL ([0-9]+\.[0-9]+).*/\1/'
}

ensure_openssl35() {
  # Make an OpenSSL >= 3.5 CLI available (system or helper container).
  local sysv cv
  sysv="$(system_openssl_version)"
  if [[ -n "$sysv" ]] && version_ge "$sysv" "3.5"; then
    ok "system OpenSSL $sysv >= 3.5 — used for s_client probes"
    return 0
  fi
  warn "system OpenSSL ${sysv:-missing} < 3.5 — using container $OSSL35_IMAGE for probes"
  require_cmd docker
  if ! docker image inspect "$OSSL35_IMAGE" >/dev/null 2>&1; then
    info "building $OSSL35_IMAGE from config/Dockerfile.openssl35"
    docker build -q -t "$OSSL35_IMAGE" -f "$CONFIG_DIR/Dockerfile.openssl35" "$CONFIG_DIR" >/dev/null \
      || die "failed to build $OSSL35_IMAGE"
  fi
  cv="$(docker run --rm "$OSSL35_IMAGE" version | sed -E 's/^OpenSSL ([0-9]+\.[0-9]+).*/\1/')"
  version_ge "$cv" "3.5" || die "container OpenSSL $cv < 3.5 — update config/Dockerfile.openssl35"
  ok "container OpenSSL $cv ready ($OSSL35_IMAGE)"
}

openssl35_native() {
  # Success when the host OpenSSL is new enough to run the probes directly.
  local sysv
  sysv="$(system_openssl_version)"
  [[ -n "$sysv" ]] && version_ge "$sysv" "3.5"
}

openssl35() {
  # Run an OpenSSL 3.5+ CLI: system binary if new enough, else the helper container.
  # The container uses default networking, which works on Linux and Docker Desktop.
  # host.docker.internal lets it reach a proxy published on the host (see
  # openssl35_host_address).
  if openssl35_native; then
    openssl "$@"
  else
    docker run --rm --add-host=host.docker.internal:host-gateway "$OSSL35_IMAGE" "$@"
  fi
}

openssl35_host_address() {
  # Address that openssl35 should use to reach a service listening on this host.
  if openssl35_native; then
    printf '127.0.0.1'
  else
    printf 'host.docker.internal'
  fi
}

# ---- s_client probe ----------------------------------------------------------
# probe_group <host> [extra s_client args...] → prints "PROTOCOL|GROUP" or "FAILED|"
probe_group() {
  local host="$1" out proto group
  shift
  out="$(openssl35 s_client -connect "${host}:443" -servername "$host" -brief "$@" </dev/null 2>&1)" || true
  proto="$(grep -m1 -oE 'Protocol version: TLSv1\.[0-9]+' <<<"$out" | awk '{print $3}')"
  # OpenSSL 3.5 -brief prints hybrid groups as "Negotiated TLS1.3 group: X"
  # but classical groups as "Peer Temp Key: X, bits".
  group="$(grep -m1 'Negotiated TLS1.3 group:' <<<"$out" | sed -E 's/.*group: *//')"
  [[ -z "$group" ]] && group="$(grep -m1 -oE 'Peer Temp Key: [A-Za-z0-9_-]+' <<<"$out" | awk '{print $4}')"
  if [[ -z "$proto" ]]; then
    printf 'FAILED|\n'
  else
    printf '%s|%s\n' "$proto" "$group"
  fi
}
