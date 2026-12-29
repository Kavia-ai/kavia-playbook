---
name: verify-pq-negotiation
description: Prove which key-exchange group real clients and servers negotiate, using OpenSSL probes, a client matrix and ALB connection logs, and return a pass, blocked or pending verdict. Use after a listener-policy change, to set a baseline before one, or when asked which clients can negotiate hybrid post-quantum TLS.
---
# Verify PQ negotiation

Prove which key-exchange group real clients and servers negotiate, and produce
evidence for a migration decision. The toolkit does the work:
`toolkit/scripts/verify-tls.sh` (OpenSSL 3.5 probes), `toolkit/scripts/client-matrix.sh`
(curl/Python/Node/Chrome direct and through a CONNECT proxy), and
`toolkit/scripts/analyze-logs.sh` (ALB connection-log distribution). A listener
is upgraded only when its real clients are observed negotiating a hybrid group.

## When to use

- After any listener-policy change (canary gate).
- Before a change, to establish the classical baseline.
- When a customer asks which clients can support hybrid post-quantum TLS.

## Procedure

1. **Preconditions.** Complete [getting-started](../../getting-started.md): AWS
   profile, region, guard accounts, and OpenSSL 3.5+ (host or the toolkit's
   Docker helper). `scripts/preflight.sh` checks all of this.
2. **Positive test.** Offer only the hybrid group and require it to succeed:
   `openssl s_client -connect <host>:443 -servername <host> -tls1_3 -groups
   X25519MLKEM768 -brief </dev/null`. The negotiated group must be
   `X25519MLKEM768`.
3. **Fallback test.** Offer only classical groups (`-groups X25519:P-256`) and
   require a successful classical handshake. Also verify TLS 1.2 still works.
   Backward compatibility is part of the pass criteria.
4. **Client matrix.** Run `scripts/client-matrix.sh` to test curl, Python,
   Node, and Chrome directly and through a Squid CONNECT proxy. Record each
   client's TLS stack, whether it is hybrid-capable, and the outcome. A client
   with an old TLS stack falling back to classical is expected data; a
   hybrid-capable client failing to connect is a blocker.
5. **Real traffic distribution.** Enable ALB connection logs
   (`scripts/setup-logging.sh`), let real traffic accumulate for at least
   several days, then run `scripts/analyze-logs.sh`. Read
   `tls_keyexchange` (field 13), `tls_protocol` (field 5), and handshake
   latency (field 7). TLS 1.3 alone is not evidence of ML-KEM.
6. **Negative control.** The positive test must fail against a classical
   endpoint. If it "passes" there, the probe is broken and its results do not
   count.

## Verdict

- **Pass:** hybrid-only probe succeeds, fallback probe succeeds, TLS 1.2
  works, no hybrid-capable client fails, and connection logs show the expected
  hybrid distribution for the target clients.
- **Blocked:** any hybrid-capable client fails, or the negative control
  succeeds.
- **Pending evidence:** not enough real traffic yet; leave the listener in
  canary and record the gap.

## Output

A private `verification-report.md` containing the four probe results, the
client matrix, the log distribution with the time window, the verdict, and the
approver. Keep generated evidence under the private project, not in the
playbook repository.

## How this is tested automatically

- The analyzer has a fixture test (`toolkit/tests/test-analyze.sh`) that runs
  against a committed synthetic log sample; CI runs it on every PR.
- Live AWS probes require an account and are run on demand via the runbook,
  not in per-PR CI.
- The same probe suite is the canary gate in the `migrate-pq-tls` workflow, so
  a Kavia run produces the same evidence a human would.
