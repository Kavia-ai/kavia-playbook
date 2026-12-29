# Runbook — hybrid post-quantum TLS on an AWS ALB (sandbox)

End-to-end procedure for standing up and verifying a hybrid PQ TLS ALB in an
isolated sandbox AWS account. Every step is idempotent; re-running is safe.

**Time:** ~30 min active work + ~10 min waiting for the first connection-log
delivery.
**Cost:** one ALB for a few hours (cents) + S3 pennies.

## 0. Prerequisites

- Sandbox AWS account credentials (access keys or IAM Identity Center).
- Local tools: aws CLI v2, docker, curl, python3. Node and Chrome optional
  (extra matrix rows).
- If the host OpenSSL is < 3.5 (`openssl version`), preflight builds a helper
  container (`pq-tls/openssl35:local`) and all s_client probes run through it.

## 1. Configure

```bash
cp .env.example .env
# edit .env: set AWS_PROFILE; review region (default us-west-2) and CIDRs
aws configure --profile pq-tls-sandbox        # or: aws configure sso --profile pq-tls-sandbox
```

## 2. Preflight

```bash
scripts/preflight.sh
```

Checks: required commands, working credentials, **account guard** (aborts if
the profile resolves to any account listed in `GUARD_PROD_ACCOUNTS`), OpenSSL ≥ 3.5
(system or container), client-tool inventory, and that
`ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` exists in the region.

Expected: `PREFLIGHT PASS` with the sandbox account ID.

## 3. Network

```bash
scripts/setup-network.sh
```

Creates VPC `10.99.0.0/16`, public subnets in two AZs, IGW, default route, and
a security group allowing tcp/443 from `0.0.0.0/0` (sandbox-only rule).
Expected: `NETWORK READY` with resource IDs.

## 4. Certificate

```bash
scripts/setup-cert.sh
```

Generates an RSA-2048 self-signed cert (`CN=pq-sandbox.test`) and imports it to
ACM. A self-signed cert is deliberate: ACM cannot publicly certify the ALB's
`*.elb.amazonaws.com` name, and this experiment asserts on the *negotiated
group*, not chain validity. Expected: `CERT READY` with the ARN.

## 5. ALB with the PQ listener policy

```bash
scripts/setup-alb.sh
```

Creates the internet-facing ALB and an HTTPS :443 listener with
`--ssl-policy ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` **set explicitly** —
CLI/CloudFormation/CDK-created listeners default to `ELBSecurityPolicy-2016-08`
(no PQ); only Console-created listeners default to the PQ policy.

Self-checks: applied policy read back from the API, `curl -k` returns
`pq-sandbox ok`, and an OpenSSL 3.5 probe negotiates TLS 1.3 — by default with
`X25519MLKEM768`.

Expected: `ALB READY` with the ALB DNS name.

## 6. Connection logging

```bash
scripts/setup-logging.sh
```

Creates `s3://pq-tls-conn-logs-<account>` (log-delivery bucket policy scoped by
`SourceAccount`, public access blocked, 7-day expiry) and enables
`connection_logs.s3.*` on the ALB.

Then, to wait for the first real log file (delivery lag is typically 5–10 min):

```bash
scripts/setup-logging.sh --verify
```

Sends 20 connections, polls S3, prints the first entry. Expected: an entry
whose field 13 is `X25519MLKEM768` (or `SecP256r1MLKEM768` /
`SecP384r1MLKEM1024`).

## 7. TLS probes

```bash
scripts/verify-tls.sh
```

| probe | s_client args | expected |
|---|---|---|
| POSITIVE | `-tls1_3 -groups X25519MLKEM768` | succeeds, group `X25519MLKEM768` |
| FALLBACK | `-tls1_3 -groups X25519:P-256` | succeeds, classical group |
| DEFAULT | `-tls1_3` | succeeds, hybrid group (OpenSSL 3.5 default) |
| TLS12 | `-tls1_2` | succeeds, TLSv1.2, classical (by design) |

Results append to `reports/tls-verify.json`; any failure exits 1.

**Negative control (assertion teeth):** point the same POSITIVE probe at any
classical endpoint — e.g.
`openssl s_client -connect github.com:443 -tls1_3 -groups X25519MLKEM768 -brief` —
it must fail to negotiate. If it "passes" there, the probe is broken, not the ALB.

## 8. Client matrix

```bash
scripts/client-matrix.sh
```

Starts a Squid CONNECT-proxy container, tests curl / python / node / headless
Chrome directly and via the proxy, records capability vs. outcome, and runs an
OpenSSL 3.5 group oracle on each path. Writes `reports/client-matrix.md`.

Expected: hybrid-capable clients PASS everywhere; older stacks PASS with
classical fallback (a data point, not a failure). Any hybrid-capable client
failing to connect at all fails the script — that is the middlebox symptom.

## 9. Log analysis

```bash
scripts/analyze-logs.sh
```

Syncs the bucket, tallies `tls_keyexchange` (field 13), `tls_protocol`
(field 5), and handshake-latency stats (field 7) into
`reports/keyexchange-summary.md`. Run it after the probes and matrix so their
traffic is included.

Sanity anchor: the count of `X25519MLKEM768` entries should be ≥ the number of
hybrid probes you ran (each verify-tls run contributes at least 2).

## 10. Teardown

```bash
scripts/teardown.sh --dry-run   # review
scripts/teardown.sh             # execute
```

Deletes ALB, listener, cert, bucket (emptied first), SG, subnets, route table,
IGW, VPC — matched by the `Project=pq-tls-sandbox` tag. Verifies no tagged
resources remain. The toolkit and `reports/` stay put.

## Troubleshooting

- **`curl: (60) SSL certificate problem`** — expected without `-k`; the cert is
  self-signed. The experiment asserts on the negotiated group, not the chain.
- **No conn_log files after 10 min** — check the bucket policy
  (`logdelivery.elasticloadbalancing.amazonaws.com` + `SourceAccount`), then
  confirm `describe-load-balancer-attributes` shows `connection_logs.s3.enabled=true`.
- **POSITIVE fails, FALLBACK passes** — the listener policy didn't apply.
  Read it back: `aws elbv2 describe-listeners --listener-arns <arn> --query 'Listeners[0].SslPolicy'`.
  A listener created without `--ssl-policy` got `ELBSecurityPolicy-2016-08`.
- **DEFAULT negotiates classical** — the probe client isn't OpenSSL 3.5+;
  preflight's container fallback should have prevented this. Check
  `docker run --rm pq-tls/openssl35:local version`.
- **Docker probes can't reach the ALB** — the helper container uses default
  Docker networking (no `--network host`), so it works on Linux and Docker
  Desktop. Check that the host has outbound access on tcp/443. The proxy probe
  reaches the host's Squid through `host.docker.internal`.
- **A script refuses to reuse or delete a resource** — the toolkit only touches
  resources tagged `ManagedBy=pq-tls-toolkit` and `Project=<TAG_PROJECT>`. If an
  ALB or bucket with the configured name already exists without those tags,
  choose a different `ALB_NAME` or `LOG_BUCKET` in `.env`.
- **macOS** — the scripts avoid GNU-only flags, but the client matrix uses
  `google-chrome`, and runs Chrome without a time limit unless `timeout` or
  `gtimeout` (`brew install coreutils`) is installed.
