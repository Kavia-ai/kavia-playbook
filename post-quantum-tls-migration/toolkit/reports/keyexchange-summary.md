# ALB connection-log summary

- source: `fixture tests/conn_log_sample.log`
- generated: 2026-12-09T02:21:55Z
- total connections analyzed: **7**

## Key exchange (tls_keyexchange, field 13)

| key exchange | connections |
|---|---:|
| X25519MLKEM768 | 3 |
| X25519 | 2 |
| SecP256r1MLKEM768 | 1 |
| secp256r1 | 1 |

## TLS protocol (tls_protocol, field 5)

| protocol | connections |
|---|---:|
| TLSv1.3 | 6 |
| TLSv1.2 | 1 |

## Handshake latency (tls_handshake_latency, field 7, seconds)

| min | avg | max | samples |
|---:|---:|---:|---:|
| 1.200 | 3.043 | 5.000 | 7 |
