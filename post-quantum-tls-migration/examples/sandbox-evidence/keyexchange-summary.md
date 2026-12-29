# ALB connection-log summary (sanitized)

- source: `s3://pq-tls-conn-logs-<sandbox-account>/conn/AWSLogs/`
- generated: 2026-12-05T20:10:48Z
- total connections analyzed: **38**

## Key exchange (tls_keyexchange, field 13)

| key exchange | connections |
|---|---:|
| X25519MLKEM768 | 30 |
| x25519 | 5 |
| (none) | 3 |

## TLS protocol (tls_protocol, field 5)

| protocol | connections |
|---|---:|
| TLSv1.3 | 34 |
| (none) | 3 |
| TLSv1.2 | 1 |

## Handshake latency (tls_handshake_latency, field 7, seconds)

| min | avg | max | samples |
|---:|---:|---:|---:|
| 0.235 | 0.239 | 0.255 | 35 |
