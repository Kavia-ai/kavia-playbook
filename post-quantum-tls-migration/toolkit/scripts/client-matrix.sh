#!/usr/bin/env bash
# Task 8 — client compatibility matrix: curl, Python, Node, Chrome (direct and
# through a local Squid CONNECT proxy), plus an OpenSSL 3.5 group oracle per path.
#
# A client with an old TLS stack falling back to CLASSICAL key exchange is a valid
# data point, not a failure. This script exits non-zero only when a HYBRID-CAPABLE
# client fails to connect at all (the middlebox/proxy symptom being hunted).
#
# Note: Squid exercises the CONNECT-tunnel path. True middlebox ClientHello-
# fragmentation issues require traffic shaping (tc/netem) — out of scope here.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env
require_state ALB_DNS "run scripts/setup-alb.sh first"
mkdir -p "$REPORTS_DIR"

URL="https://$ALB_DNS/"
EXPECT_BODY="pq-sandbox ok"
SQUID_CONTAINER="${SQUID_CONTAINER:-pq-tls-squid}"
SQUID_PORT="${SQUID_PORT:-3128}"
PROXY="http://127.0.0.1:$SQUID_PORT"
REPORT="$REPORTS_DIR/client-matrix.md"
TS="$(date -u +%FT%TZ)"

ROWS=()          # markdown table rows
HARD_FAILURES=0  # hybrid-capable client that could not connect directly

add_row() { ROWS+=("$1"); }

semver_ge() { version_ge "$1" "$2"; }

# --- Squid proxy -------------------------------------------------------------------
start_squid() {
  docker rm -f "$SQUID_CONTAINER" >/dev/null 2>&1 || true
  info "starting Squid proxy container ($SQUID_CONTAINER, port $SQUID_PORT)"
  docker run -d --name "$SQUID_CONTAINER" -p "$SQUID_PORT:3128" ubuntu/squid:latest >/dev/null
  for _ in $(seq 1 30); do
    curl -sk -x "$PROXY" --max-time 2 https://example.com/ -o /dev/null 2>&1 && return 0
    sleep 2
  done
  warn "Squid did not become ready — proxy rows will be marked SKIP"
  return 1
}
PROXY_UP=0
start_squid && PROXY_UP=1
trap 'docker rm -f "$SQUID_CONTAINER" >/dev/null 2>&1 || true' EXIT

# --- fetch helpers -------------------------------------------------------------------
body_matches() { grep -q "$EXPECT_BODY" <<<"$1"; }

fetch_curl() { # fetch_curl [proxy]
  local extra=(); [[ -n "${1:-}" ]] && extra=(-x "$1")
  curl -sk --max-time 15 "${extra[@]}" "$URL" 2>/dev/null || true
}

fetch_python() { # fetch_python [proxy]
  python3 - "$URL" "${1:-}" <<'PY' 2>/dev/null || true
import sys, ssl
url, proxy = sys.argv[1], sys.argv[2]
try:
    import requests, urllib3
    urllib3.disable_warnings()
    proxies = {"http": proxy, "https": proxy} if proxy else None
    r = requests.get(url, verify=False, timeout=15, proxies=proxies)
    print(r.text, end="")
except ImportError:
    import urllib.request
    ctx = ssl._create_unverified_context()
    handler = urllib.request.ProxyHandler({"http": proxy, "https": proxy}) if proxy \
        else urllib.request.ProxyHandler({})
    opener = urllib.request.build_opener(handler, urllib.request.HTTPSHandler(context=ctx))
    print(opener.open(url, timeout=15).read().decode(), end="")
PY
}

fetch_node() { # fetch_node [proxy]
  local proxy="${1:-}"
  if [[ -n "$proxy" ]]; then
    NODE_TLS_REJECT_UNAUTHORIZED=0 NODE_USE_ENV_PROXY=1 HTTPS_PROXY="$proxy" HTTP_PROXY="$proxy" \
      node -e 'fetch(process.argv[1]).then(r=>r.text()).then(t=>process.stdout.write(t)).catch(()=>process.exit(1))' "$URL" 2>/dev/null || true
  else
    NODE_TLS_REJECT_UNAUTHORIZED=0 \
      node -e 'fetch(process.argv[1]).then(r=>r.text()).then(t=>process.stdout.write(t)).catch(()=>process.exit(1))' "$URL" 2>/dev/null || true
  fi
}

fetch_chrome() { # fetch_chrome [proxy]
  local extra=() profile
  profile="$(mktemp -d)"
  [[ -n "${1:-}" ]] && extra=(--proxy-server="$1")
  with_timeout 30 google-chrome --headless --disable-gpu --no-first-run --no-default-browser-check \
    --ignore-certificate-errors --user-data-dir="$profile" \
    "${extra[@]}" --dump-dom "$URL" 2>/dev/null || true
  rm -rf "$profile"
}

with_timeout() { # with_timeout <seconds> <command...>
  # macOS has no `timeout` by default: use GNU `timeout`/`gtimeout` when present,
  # otherwise run without a time limit.
  local secs="$1"; shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$secs" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then
    gtimeout "$secs" "$@"
  else
    "$@"
  fi
}

verdict() { # verdict <body> <capable> <client> <path>
  local body="$1" capable="$2" client="$3" path="$4"
  if body_matches "$body"; then
    printf 'PASS'
  elif [[ "$PROXY_UP" == "0" && "$path" == "proxy" ]]; then
    printf 'SKIP (proxy down)'
  else
    [[ "$capable" == "yes" && "$path" == "direct" ]] && HARD_FAILURES=$((HARD_FAILURES+1))
    printf 'FAIL'
  fi
}

# --- per-client rows ------------------------------------------------------------------
info "running client matrix against $URL"

# curl
CURL_V="$(curl -V | head -1)"
CURL_SSLV="$(sed -E 's/.*OpenSSL\/([0-9]+\.[0-9]+).*/\1/' <<<"$CURL_V")"
CURL_CAPABLE="no"; [[ "$CURL_V" == *OpenSSL* ]] && semver_ge "$CURL_SSLV" "3.5" && CURL_CAPABLE="yes"
D="$(fetch_curl)"; P=""; [[ "$PROXY_UP" == "1" ]] && P="$(fetch_curl "$PROXY")"
add_row "| curl | $CURL_V | $CURL_CAPABLE | $(verdict "$D" "$CURL_CAPABLE" curl direct) | $([[ "$PROXY_UP" == "1" ]] && verdict "$P" "$CURL_CAPABLE" curl proxy || echo 'SKIP (proxy down)') | |"

# python
PY_SSL="$(python3 -c 'import ssl; print(ssl.OPENSSL_VERSION)')"
PY_SSLV="$(sed -E 's/^OpenSSL ([0-9]+\.[0-9]+).*/\1/' <<<"$PY_SSL")"
PY_CAPABLE="no"; semver_ge "$PY_SSLV" "3.5" && PY_CAPABLE="yes"
PY_IMPL="urllib"; python3 -c 'import requests' 2>/dev/null && PY_IMPL="requests"
D="$(fetch_python)"; P=""; [[ "$PROXY_UP" == "1" ]] && P="$(fetch_python "$PROXY")"
add_row "| python ($PY_IMPL) | ssl: $PY_SSL | $PY_CAPABLE | $(verdict "$D" "$PY_CAPABLE" python direct) | $([[ "$PROXY_UP" == "1" ]] && verdict "$P" "$PY_CAPABLE" python proxy || echo 'SKIP (proxy down)') | |"

# node
if command -v node >/dev/null 2>&1; then
  NODE_V="$(node --version)"; NODE_SSL="$(node -p process.versions.openssl)"
  NODE_SSLV="$(sed -E 's/^([0-9]+\.[0-9]+).*/\1/' <<<"$NODE_SSL")"
  NODE_CAPABLE="no"; semver_ge "$NODE_SSLV" "3.5" && NODE_CAPABLE="yes"
  D="$(fetch_node)"; P=""; [[ "$PROXY_UP" == "1" ]] && P="$(fetch_node "$PROXY")"
  add_row "| node fetch | $NODE_V, openssl: $NODE_SSL | $NODE_CAPABLE | $(verdict "$D" "$NODE_CAPABLE" node direct) | $([[ "$PROXY_UP" == "1" ]] && verdict "$P" "$NODE_CAPABLE" node proxy || echo 'SKIP (proxy down)') | proxy via NODE_USE_ENV_PROXY=1 (best effort) |"
else
  add_row "| node fetch | not installed | - | SKIP | SKIP | |"
fi

# chrome
if command -v google-chrome >/dev/null 2>&1; then
  CHROME_V="$(google-chrome --version)"
  CHROME_MAJOR="$(sed -E 's/Google Chrome ([0-9]+).*/\1/' <<<"$CHROME_V")"
  CHROME_CAPABLE="no"; [[ -n "$CHROME_MAJOR" && "$CHROME_MAJOR" -ge 131 ]] && CHROME_CAPABLE="yes"
  D="$(fetch_chrome)"; P=""; [[ "$PROXY_UP" == "1" ]] && P="$(fetch_chrome "$PROXY")"
  add_row "| chrome (headless) | $CHROME_V | $CHROME_CAPABLE | $(verdict "$D" "$CHROME_CAPABLE" chrome direct) | $([[ "$PROXY_UP" == "1" ]] && verdict "$P" "$CHROME_CAPABLE" chrome proxy || echo 'SKIP (proxy down)') | negotiated group: see ALB connection logs |"
else
  add_row "| chrome (headless) | not installed | - | SKIP | SKIP | |"
fi

# firefox — headless self-signed bypass is not scriptable without a prepared profile
if command -v firefox >/dev/null 2>&1; then
  add_row "| firefox | $(firefox --version 2>/dev/null | head -1) | ? | SKIP | SKIP | headless self-signed override needs a prepared profile — test manually |"
fi

# --- group oracle (what does each PATH negotiate?) --------------------------------------
info "running group oracle (OpenSSL 3.5 s_client) per path"
DIRECT_PROBE="$(probe_group "$ALB_DNS" -tls1_3)"
DIRECT_GROUP="${DIRECT_PROBE##*|}"
PROXY_GROUP=""
if [[ "$PROXY_UP" == "1" ]]; then
  PROXY_PROBE="$(openssl35 s_client -proxy "$(openssl35_host_address):$SQUID_PORT" -connect "$ALB_DNS:443" \
    -servername "$ALB_DNS" -tls1_3 -brief </dev/null 2>&1 || true)"
  PROXY_GROUP="$(grep -m1 'Negotiated TLS1.3 group:' <<<"$PROXY_PROBE" | sed -E 's/.*group: *//')"
fi

# --- report -----------------------------------------------------------------------------
{
  echo "# Client compatibility matrix — pq-tls sandbox"
  echo
  echo "- target: \`$URL\`"
  echo "- generated: $TS"
  echo "- proxy: Squid CONNECT tunnel on 127.0.0.1:$SQUID_PORT (container $SQUID_CONTAINER)"
  echo
  echo "| client | TLS stack | hybrid-capable | direct | via proxy | notes |"
  echo "|---|---|---|---|---|---|"
  printf '%s\n' "${ROWS[@]}"
  echo
  echo "## Path group oracle (OpenSSL 3.5 s_client)"
  echo
  echo "| path | negotiated group |"
  echo "|---|---|"
  echo "| direct | ${DIRECT_GROUP:-FAILED} |"
  echo "| via Squid CONNECT | ${PROXY_GROUP:-SKIP (proxy down)} |"
  echo
  echo "## Interpretation"
  echo
  echo "- Clients whose TLS stack predates OpenSSL 3.5 / Chrome 131 negotiate a"
  echo "  **classical** group — expected backward-compatible fallback, not a failure."
  echo "- Per-client negotiated groups (beyond the oracle) are attributed from the ALB"
  echo "  connection logs: run \`scripts/analyze-logs.sh\` after this matrix and correlate"
  echo "  by time window."
  echo "- Squid exercises the CONNECT-tunnel path only. True middlebox ClientHello-"
  echo "  fragmentation issues require traffic shaping (tc/netem) — out of scope here."
} >"$REPORT"

cat "$REPORT"
echo

if [[ "$HARD_FAILURES" -gt 0 ]]; then
  die "$HARD_FAILURES hybrid-capable client(s) failed direct connection — see $REPORT"
fi
ok "CLIENT MATRIX COMPLETE — $REPORT"
