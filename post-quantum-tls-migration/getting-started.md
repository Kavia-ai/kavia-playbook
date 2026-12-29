# Getting started

## Prerequisites

- Linux or macOS with bash, `aws` CLI v2, `curl`, `python3`, and `docker`.
- AWS credentials for a **sandbox account** (a dedicated test account, never
  your production account). Either static keys (`aws configure --profile`)
  or IAM Identity Center (`aws configure sso --profile`).
- IAM permissions for: EC2 (VPC, subnets, IGW, route tables, security groups),
  ELBv2, ACM (import/delete), S3 (bucket create/policy/delete), STS, Resource
  Groups Tagging API.
- OpenSSL 3.5+ for the client probes. If the host OpenSSL is older, the toolkit
  builds a small `alpine:3.22` helper image and runs probes through Docker.
- Node and a Chromium browser are optional; the client matrix records them
  when present and skips them otherwise.

## Setup checks

1. Copy `toolkit/.env.example` to `toolkit/.env`.
2. Set `AWS_PROFILE` and `AWS_REGION` (default `us-west-2`).
3. **Set `GUARD_PROD_ACCOUNTS` to your production account IDs.** Preflight, the
   setup scripts and teardown hard-fail if the profile resolves to one of them,
   and refuse to run at all when the list is empty. Set `ALLOW_EMPTY_GUARD=1`
   only when the credentials could never reach a production account.
4. From `toolkit/`, run `scripts/preflight.sh`. It validates credentials,
   account guard, tool versions, and that
   `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` exists in your region.
5. Run the fixture test: `tests/test-analyze.sh`. It validates the connection
   log analyzer against known counts and needs no AWS access.

## What the toolkit creates

`setup-network.sh` → `setup-cert.sh` → `setup-alb.sh` → `setup-logging.sh`
build a VPC (10.99.0.0/16 by default), two public subnets, an internet-facing
ALB with an HTTPS :443 listener using the hybrid PQ policy, a self-signed
certificate imported into ACM, a fixed-response default action, and an S3
bucket for connection logs. Every resource is tagged `Project=pq-tls-sandbox`
so `teardown.sh` removes exactly those resources.

## Safety notes

- The sandbox security group opens tcp/443 to `0.0.0.0/0` and the certificate
  is self-signed. This is acceptable for a throwaway verification endpoint
  that serves a fixed response; it is not a production pattern.
- The scripts are idempotent and safe to re-run. They never modify an existing
  production listener — `setup-alb.sh` creates its own ALB.
- Run `scripts/teardown.sh --dry-run` before `scripts/teardown.sh` to review
  exactly what will be deleted.
