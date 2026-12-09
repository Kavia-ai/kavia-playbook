# Client compatibility matrix — pq-tls sandbox (sanitized)

- target: `https://pq-tls-sandbox-<id>.us-west-2.elb.amazonaws.com/`
- generated: 2026-12-05T20:08:51Z
- proxy: Squid CONNECT tunnel on 127.0.0.1:3128 (container pq-tls-squid)

| client | TLS stack | hybrid-capable | direct | via proxy | notes |
|---|---|---|---|---|---|
| curl | curl 8.16.0 (Linux) libcurl/8.16.0 OpenSSL/3.0.18 zlib/1.3.1 zstd/1.5.7 libidn2/2.3.8 libssh2/1.11.1 nghttp2/1.67.1 | no | PASS | PASS | |
| python (requests) | ssl: OpenSSL 3.0.18 30 Sep 2025 | no | PASS | PASS | |
| node fetch | v25.6.1, openssl: 3.5.5 | yes | PASS | PASS | proxy via NODE_USE_ENV_PROXY=1 (best effort) |
| chrome (headless) | Google Chrome 157.0.8103.78 | yes | PASS | PASS | negotiated group: see ALB connection logs |
| firefox | Mozilla Firefox 161.0 | ? | SKIP | SKIP | headless self-signed override needs a prepared profile — test manually |

## Path group oracle (OpenSSL 3.5 s_client)

| path | negotiated group |
|---|---|
| direct | X25519MLKEM768 |
| via Squid CONNECT | X25519MLKEM768 |

## Interpretation

- Clients whose TLS stack predates OpenSSL 3.5 / Chrome 131 negotiate a
  **classical** group — expected backward-compatible fallback, not a failure.
- Per-client negotiated groups (beyond the oracle) are attributed from the ALB
  connection logs: run `scripts/analyze-logs.sh` after this matrix and
  correlate by time window.
- Squid exercises the CONNECT-tunnel path only. True middlebox ClientHello-
  fragmentation issues require traffic shaping (tc/netem) — out of scope here.
