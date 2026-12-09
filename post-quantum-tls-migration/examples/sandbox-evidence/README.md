# Sandbox evidence (sanitized)

Captured 2026-12-05 from a disposable sandbox ALB in us-west-2, created by the
`toolkit/` scripts and removed with `teardown.sh`. Account IDs, hostnames, and
local paths are replaced with placeholders; the measurements are unchanged.

| File | What it shows |
| --- | --- |
| [probe-results.json](probe-results.json) | OpenSSL 3.5 probes: hybrid-only, classical-only, default, TLS 1.2 — all PASS |
| [client-matrix.md](client-matrix.md) | curl, Python, Node and Chrome, direct and through a Squid CONNECT proxy; hybrid oracle on both paths |
| [keyexchange-summary.md](keyexchange-summary.md) | First 38 ALB connection-log entries: 30 hybrid, 5 classical, 3 TCP-only; handshake latency |

Notes on reading the evidence:

- `(none)` key exchange and `-` protocol rows are TCP connections that closed
  before a ClientHello (browser preconnect sockets). They carry no TLS data.
- Classical `x25519` values appear lowercase in logs; hybrid values appear as
  `X25519MLKEM768`.
- Latency here is from one client region to us-west-2 (about 240 ms RTT), so it
  is a comparison baseline, not a universal number.
