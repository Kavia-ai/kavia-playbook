# Production notes — applying hybrid PQ TLS beyond the sandbox

The sandbox proves the mechanics. Real environments (Kavia's own SaaS, or a
customer's) add the considerations below. Read this *before* touching a
production listener.

## 1. Map every TLS hop first

Changing the ALB listener policy only protects the **client → ALB** hop.

- **CloudFront in front?** Then browser→CloudFront and CloudFront→origin are
  *separate* TLS connections. The ALB policy change alone leaves the
  browser→CloudFront hop classical. Check for distributions fronting the ALB
  before claiming coverage. (Kavia's APAC expansion plans include CloudFront —
  verify per environment.)
- **ALB → targets:** AWS derives the *backend* security policy from the
  listener policy. With a PQ listener policy, backend HTTPS connections use
  `ELBSecurityPolicy-TLS13-1-0-PQ-2025-09`. HTTP target groups have no TLS on
  that hop at all. Upgrading the *target's* terminator (e.g. Nginx linked
  against OpenSSL 3.5+) and verifying at the target (`$ssl_curve` in Nginx
  logs) is a separate task.
- **Workload → AWS APIs** (S3, KMS, …): AWS supports hybrid TLS on these
  endpoints. Whether a given client negotiates it depends on the OpenSSL build
  its runtime links (check Python's `ssl.OPENSSL_VERSION`, the container base
  image, etc.). Verify with CloudTrail `tlsDetails.keyExchange`.
- **Workload → databases/queues/external APIs** (MongoDB, Neo4j, RabbitMQ,
  ElastiCache, EFS, third parties): inventory separately by endpoint, client
  library, and TLS terminator. Prioritize paths carrying long-lived customer
  source code, credentials, or backups. A hop counts as upgraded only after
  verifying what the real client and server negotiate.

## 2. DuploCloud reconciliation (Kavia's real accounts)

Kavia's infrastructure is **DuploCloud-managed**. A listener policy changed
directly in AWS may be reverted as drift on the next DuploCloud sync, or cause
plan noise. For real environments:

1. Make the change **through DuploCloud** (portal or its Terraform provider),
   or
2. Coordinate with the platform team first, and record the manual change in
   the same change ticket.

The sandbox account is not DuploCloud-managed, which is why direct CLI was
safe there.

## 3. Compatibility strategy: use the *Res* policy

`ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` is AWS's recommended rollout
policy: TLS 1.3 clients that can do ML-KEM get hybrid key exchange; everything
else (TLS 1.3 classical, TLS 1.2) keeps working unchanged. There is no flag
day. Move to stricter policies only after measuring (see §5).

## 4. The middlebox caveat

The hybrid ClientHello is larger (ML-KEM key shares) and some enterprise
proxies/IDS mishandle it — typically as handshake failures or added latency,
sometimes only when the ClientHello fragments across TCP segments. Before
production:

- Test the real client surface (web app, CLI, IDE extensions, SSE/streaming
  clients) **through the same proxies enterprise customers use**.
- A Squid CONNECT tunnel (as in this toolkit's matrix) is a smoke test, not a
  middlebox simulation — faithful fragmentation testing needs traffic shaping
  (`tc`/`netem`) or the customer's actual proxy.
- Watch handshake failures and `tls_handshake_latency` (field 7) in connection
  logs during canary.

## 5. Measure before and after

Enable connection logs *before* changing the policy so you have a baseline.

- `tls_keyexchange` (field 13) distribution over time = which clients
  negotiate hybrid vs. fall back. This is the number that answers "which
  customer clients still need classical TLS".
- `tls_protocol` (field 5) ≠ key exchange. TLS 1.3 alone tells you nothing
  about ML-KEM — always read field 13.
- Keep the logs; they are the audit trail and the customer-facing evidence.

## 6. CNSA 2.0 is a separate deployment profile

If a customer explicitly requires CNSA 2.0 (ML-KEM-1024 / FIPS 203), don't
stretch the general policy to fit: AWS offers dedicated CNSA2 interop listener
policies, and the requirement also pulls in signature algorithms and backend
connections (backend policy
`ELBSecurityPolicy-TLS13-1-2-CNSA2-INTEROP3-FIPS-PQ-2026-07`). Treat it as its
own profile with its own verification pass. Recommended path per AWS: first
move to an RFC 9151 interop policy, validate clients, then transition to the
CNSA 2.0 interop policy.

## 7. Customer-migration checklist (what Kavia can productize)

The reusable shape of an engagement:

1. **Inventory** TLS terminators and hops (ALBs, CloudFront, target-side TLS,
   AWS API clients, DB/queue clients).
2. **Baseline** connection logs; report current `tls_keyexchange` distribution.
3. **Canary** one ALB with the *Res* PQ policy through IaC (see
   `iac/alb-pq-listener.md`), verify with this toolkit's probes.
4. **Client matrix** through customer-realistic proxies.
5. **Roll out** remaining ALBs; watch handshake failures and latency.
6. **Report** hybrid vs. classical share over time; queue backend hops and
   workload clients as follow-on phases.
