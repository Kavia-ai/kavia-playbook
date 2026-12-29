# Scripts guide

## Guide maintenance rules

- Keep this `Kavia.md` and `AGENTS.md` in this folder byte-identical, within **200 lines**.
- Return to the [toolkit guide](../Kavia.md) for layout and the [use-case guide](../../Kavia.md) for safety rules.

## Script catalogue

- `lib.sh`: shared helpers; source it, never run it.
- `preflight.sh`: credentials, production guard, tool versions, PQ policy availability.
- `setup-network.sh`: VPC, two public subnets, internet gateway, routes, security group.
- `setup-cert.sh`: self-signed certificate imported into ACM.
- `setup-alb.sh`: internet-facing ALB, HTTPS listener with an explicit PQ policy, fixed response.
- `setup-logging.sh`: log bucket, bucket policy, lifecycle rule, ALB connection logs; `--verify` waits for a real log.
- `verify-tls.sh`: hybrid-only, classical-only, default and TLS 1.2 probes; non-zero exit on any failure.
- `client-matrix.sh`: curl, Python, Node and Chrome, direct and through a Squid proxy.
- `analyze-logs.sh`: tallies `tls_keyexchange`, `tls_protocol` and handshake latency; `--fixture FILE` for tests.
- `teardown.sh`: deletes owned resources recorded in state; `--dry-run` previews.

## Conventions

- Start with `set -euo pipefail`, then `source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"` and `load_env`.
- Scripts that create or delete resources call `guard_not_production` before any AWS call.
- Look a resource up before creating it; record IDs with `state_set`.
- Tag every resource with `ec2_tag_spec` or equivalent so ownership checks and teardown work.
- Before reusing or deleting a root resource, call `elb_owned`, `bucket_owned`, `ec2_owned` or `acm_owned`.
- Log with `info`, `ok`, `warn` and `die`; helpers that print a value must log to stderr.
- Wait with bounded polling loops that print progress; avoid long silent waits.

## Portability

- Target Linux and macOS: no `grep -P`, `xargs -r`, `mktemp --suffix`, `sed -i` without a suffix, or bare `timeout`.
- Use `awk` for tab-separated parsing and `gzip -dc` rather than `zcat` for `.gz` files.
- Keep OpenSSL probes inside `openssl35`; the container path must not need `--network host`.
- Reach a host service from the container through `openssl35_host_address`.

## AWS and OpenSSL details that have caused bugs

- ACM `describe-certificate` returns `Certificate.Status`, not `CertificateDetail.Status`.
- ELB writes a plain-text `ELBConnectionLogTestFile` first; filter log keys on `conn_log_`.
- OpenSSL 3.5 `-brief` prints hybrid groups as `Negotiated TLS1.3 group` and classical ones as `Peer Temp Key`.
- Classical key exchange appears lowercase in connection logs, for example `x25519`.
- Connection-log parsing assumes mutual TLS is off; field positions shift when client-certificate subjects contain spaces.

## Checks before a change is ready

- `bash -n` and `shellcheck -S error` pass on every changed script.
- `tests/test-analyze.sh` and `tests/test-safety.sh` pass without AWS credentials.
- A destructive change has been run with `--dry-run` before a live run.
