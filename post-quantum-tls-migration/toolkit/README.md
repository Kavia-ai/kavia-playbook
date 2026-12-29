# pq-tls-toolkit

Prove hybrid post-quantum TLS (ML-KEM) on an AWS Application Load Balancer — and
reuse the same scripts to help others migrate.

Built from a working sandbox experiment: enable the AWS hybrid PQ listener
policy, verify the negotiated key-exchange group directly, measure with ALB
connection logs, and check which clients still fall back to classical TLS.

## What it does

1. Stands up an isolated sandbox: VPC, internet-facing ALB with the AWS hybrid
   post-quantum listener policy `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`,
   a self-signed cert in ACM, and an HTTPS :443 listener returning a fixed 200.
2. Verifies TLS negotiation with OpenSSL 3.5 probes (hybrid-only, classical-only,
   default, TLS 1.2).
3. Enables ALB connection logs and tallies `tls_keyexchange` / `tls_protocol` /
   handshake latency from S3.
4. Runs a client compatibility matrix (curl, Python, Node, Chrome) directly and
   through a local Squid CONNECT proxy.
5. Tears down the resources it created when finished, after checking each
   one carries the toolkit's ownership tags.

## Prerequisites

- Linux/macOS with: `aws` CLI v2, `curl`, `python3`, `docker`, and bash.
- Credentials for a **sandbox AWS account** (never a production account — set
  `GUARD_PROD_ACCOUNTS` in `.env` to your production account IDs so the scripts
  that create or delete resources hard-fail against them).
- IAM permissions for: EC2 (VPC/IGW/subnets/SG/route tables), ELBv2, ACM
  (import/delete), S3 (bucket create/policy/delete), STS, Resource Groups
  Tagging API.
- Host OpenSSL does **not** need to be 3.5 — probes run in a small
  `alpine:3.22` container when the system OpenSSL is older.

## Quickstart

```bash
cp .env.example .env           # then edit AWS_PROFILE
aws configure --profile pq-tls-sandbox   # or: aws configure sso --profile pq-tls-sandbox

scripts/preflight.sh           # credentials, guard, tools, policy availability
scripts/setup-network.sh       # VPC, subnets, IGW, routes, SG
scripts/setup-cert.sh          # self-signed cert -> ACM
scripts/setup-alb.sh           # ALB + HTTPS listener w/ explicit PQ policy
scripts/setup-logging.sh       # S3 bucket + connection logs
scripts/verify-tls.sh          # POSITIVE / FALLBACK / DEFAULT / TLS12 probes
scripts/setup-logging.sh --verify   # wait for first conn_log file (~10 min)
scripts/client-matrix.sh       # curl/python/node/chrome, direct + Squid proxy
scripts/analyze-logs.sh        # tls_keyexchange tally + latency stats
scripts/teardown.sh            # delete everything (supports --dry-run)
```

Expected core result: `verify-tls.sh` prints
`POSITIVE proto=TLSv1.3 group=X25519MLKEM768 PASS`, and the connection-log
summary shows hybrid groups dominating.

## Layout

| path | purpose |
|---|---|
| `scripts/` | all executable steps (source `scripts/lib.sh`) |
| `config/` | `.env` material, generated cert/key (gitignored), live `state.env` |
| `docs/runbook.md` | end-to-end procedure with expected outputs |
| `docs/production-notes.md` | what changes when applying this to real environments |
| `iac/alb-pq-listener.md` | CLI / CloudFormation / Terraform snippets |
| `reports/` | generated evidence: preflight, tls-verify.json, client-matrix.md, keyexchange-summary.md |
| `tests/` | fixture test for the log analyzer (`tests/test-analyze.sh`) |

## Safety

- `preflight.sh`, the `setup-*.sh` scripts and `teardown.sh` re-check the caller
  account and refuse to run against a guarded production account, or when
  `GUARD_PROD_ACCOUNTS` is empty. `verify-tls.sh`, `client-matrix.sh` and
  `analyze-logs.sh` only read from the sandbox ALB and its log bucket, and do
  not change AWS resources.
- Resources are created with `Project=pq-tls-sandbox` and
  `ManagedBy=pq-tls-toolkit`. Setup and teardown only reuse or delete a
  resource that carries both tags.
- The security group opens tcp/443 to `0.0.0.0/0` — acceptable for a throwaway
  fixed-response sandbox, not for anything real.
- Cost while running: one ALB (~$0.023/hr + LCU) + S3 pennies. Run
  `teardown.sh` when done.

## Sources

- AWS ELB docs — *Security policies for your Application Load Balancer* (PQ
  policy names, supported groups, CLI default caveat).
- AWS ELB docs — *Connection logs for your Application Load Balancer* (field
  positions 5/7/13, delivery format and lag).
- OpenSSL 3.5 `CHANGES.md` — ML-KEM (FIPS 203) and the three TLS hybrid groups
  `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`.
