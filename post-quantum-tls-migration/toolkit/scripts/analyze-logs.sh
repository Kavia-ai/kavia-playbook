#!/usr/bin/env bash
# Task 7 — analyze ALB connection logs: tally tls_keyexchange (field 13) and
# tls_protocol (field 5), compute handshake-latency stats (field 7).
#
# Usage:
#   scripts/analyze-logs.sh                 sync logs from S3 and analyze
#   scripts/analyze-logs.sh --fixture FILE  analyze a local log file (used by tests)
#
# Field layout (space-delimited; AWS appends new fields at the end):
#   1 timestamp, 2 client_ip, 3 client_port, 4 listener_port, 5 tls_protocol,
#   6 tls_cipher, 7 tls_handshake_latency (seconds, ms precision), 8-10 client-cert
#   fields ('-' when mTLS is off, as in this sandbox), 11 tls_verify_status,
#   12 conn_trace_id, 13 tls_keyexchange, 14 elb, 15 ip_address.
# NOTE: if mTLS were enabled, field 8 (cert subject) can contain spaces and shift
# later columns — this parser assumes mTLS is OFF.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

FIXTURE=""
if [[ "${1:-}" == "--fixture" ]]; then
  FIXTURE="${2:?--fixture requires a file path}"
else
  load_env
  require_state LOG_BUCKET "run scripts/setup-logging.sh first"
  LOG_PREFIX="${LOG_PREFIX:-conn}"
fi

TMPDIR_WORK="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_WORK"' EXIT

if [[ -n "$FIXTURE" ]]; then
  cp "$FIXTURE" "$TMPDIR_WORK/sample.log"
  RAW="$TMPDIR_WORK/sample.log"
  SOURCE_DESC="fixture $FIXTURE"
else
  info "syncing s3://$LOG_BUCKET/$LOG_PREFIX/AWSLogs/ ..."
  awsx s3 sync "s3://$LOG_BUCKET/$LOG_PREFIX/AWSLogs/" "$TMPDIR_WORK/logs" >/dev/null
  : >"$TMPDIR_WORK/all.log"
  # find -exec ... + runs gzip only when files exist; portable to GNU and BSD.
  find "$TMPDIR_WORK/logs" -name '*.log.gz' -exec gzip -dc {} + >>"$TMPDIR_WORK/all.log" 2>/dev/null || true
  RAW="$TMPDIR_WORK/all.log"
  SOURCE_DESC="s3://$LOG_BUCKET/$LOG_PREFIX/AWSLogs/"
fi

[[ -s "$RAW" ]] || die "no connection-log data found in $SOURCE_DESC"

# --- tally ------------------------------------------------------------------------
SUMMARY="$(awk '
  {
    total++
    proto=$5; if (proto==""||proto=="-") proto="(none)"
    protos[proto]++
    kx=$13;   if (kx==""||kx=="-")   kx="(none)"
    kxs[kx]++
    lat=$7
    if (lat != "-" && lat+0 == lat) {
      n++; sum+=lat
      if (min=="" || lat<min) min=lat
      if (lat>max) max=lat
    }
  }
  END {
    printf "TOTAL\t%d\n", total
    for (k in kxs)    printf "KX\t%s\t%d\n", k, kxs[k]
    for (p in protos) printf "PROTO\t%s\t%d\n", p, protos[p]
    if (n>0) printf "LAT\t%.3f\t%.3f\t%.3f\t%d\n", min, sum/n, max, n
  }' "$RAW")"

summary_rows() {
  # Print the SUMMARY lines whose first tab-separated field equals $1 (portable; no grep -P).
  awk -F'\t' -v tag="$1" '$1 == tag' <<<"$SUMMARY"
}

TOTAL="$(summary_rows TOTAL | cut -f2)"

# --- report -------------------------------------------------------------------------
mkdir -p "$REPORTS_DIR"
REPORT="$REPORTS_DIR/keyexchange-summary.md"
{
  echo "# ALB connection-log summary"
  echo
  echo "- source: \`$SOURCE_DESC\`"
  echo "- generated: $(date -u +%FT%TZ)"
  echo "- total connections analyzed: **$TOTAL**"
  echo
  echo "## Key exchange (tls_keyexchange, field 13)"
  echo
  echo "| key exchange | connections |"
  echo "|---|---:|"
  summary_rows KX | sort -t$'\t' -k3 -nr | while IFS=$'\t' read -r _ k v; do
    echo "| $k | $v |"
  done
  echo
  echo "## TLS protocol (tls_protocol, field 5)"
  echo
  echo "| protocol | connections |"
  echo "|---|---:|"
  summary_rows PROTO | sort -t$'\t' -k3 -nr | while IFS=$'\t' read -r _ p v; do
    echo "| $p | $v |"
  done
  LAT_LINE="$(summary_rows LAT)"
  if [[ -n "$LAT_LINE" ]]; then
    LAT_MIN="$(cut -f2 <<<"$LAT_LINE")"; LAT_AVG="$(cut -f3 <<<"$LAT_LINE")"
    LAT_MAX="$(cut -f4 <<<"$LAT_LINE")"; LAT_N="$(cut -f5 <<<"$LAT_LINE")"
    echo
    echo "## Handshake latency (tls_handshake_latency, field 7, seconds)"
    echo
    echo "| min | avg | max | samples |"
    echo "|---:|---:|---:|---:|"
    echo "| $LAT_MIN | $LAT_AVG | $LAT_MAX | $LAT_N |"
  fi
} >"$REPORT"

# --- print to stdout too ---------------------------------------------------------------
echo
ok "connection-log summary ($SOURCE_DESC)"
echo
column -t -s $'\t' <<<"$SUMMARY" | sed 's/^/  /'
echo
ok "report written: $REPORT"

# stdout machine-readable copy for tests
cat "$REPORT"
