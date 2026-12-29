---
name: tls-endpoint-inventory
description: Review a codebase and AWS account read-only to find every TLS termination point, client stack and current key-exchange status before a post-quantum migration. Use when starting a hybrid post-quantum TLS assessment or before any listener change.
---
# TLS endpoint inventory

Review a customer's codebase and AWS account to find every place TLS terminates,
which client library and TLS terminator each connection uses, and whether the
path already negotiates hybrid post-quantum key exchange. Output is a private
inventory table. This skill is read-only: do not change listeners, policies,
or application configuration.

## When to use

- Starting a post-quantum migration assessment for a codebase or AWS account.
- Before any listener-policy change, to learn which clients and hops are affected.
- When deciding whether a customer needs the general hybrid policy or a CNSA
  2.0 profile (ML-KEM-1024).

## Procedure

1. **Application code.** Search the project for TLS client usage: HTTP clients
   (`requests`, `httpx`, `urllib`, `fetch`, `axios`, `curl` wrappers), AWS SDK
   clients (`boto3`, SDK v3), and database/queue clients (MongoDB, Neo4j,
   RabbitMQ/AMQP, Redis/ElastiCache, Postgres/RDS, EFS/NFS). Note the library,
   the endpoint each call targets, and any custom CA, `verify=False`, or TLS
   version/group settings.
2. **Infrastructure code.** In Terraform, CloudFormation, CDK, Helm, or
   Kubernetes manifests, find ALB/NLB listeners and their `SslPolicy`, target
   group protocols (HTTP vs HTTPS), CloudFront distributions and origins,
   Nginx/ingress TLS settings, and service meshes. Record whether the policy is
   set explicitly (CLI/CloudFormation/CDK-created listeners default to
   `ELBSecurityPolicy-2016-08`, which has no ML-KEM).
3. **Live AWS state, read-only.** With the customer's credentials, describe
   load balancers, listeners, target groups, CloudFront distributions, ACM
   certificates, and the runtime OpenSSL build of Python workers
   (`python3 -c 'import ssl; print(ssl.OPENSSL_VERSION)'`). Do not create or
   modify resources.
4. **Classify.** For every hop record: endpoint, data carried (source code,
   credentials, backups, telemetry), client library and OpenSSL version,
   server/TLS terminator, current negotiated group if known, and priority.
   Long-lived customer source code, credentials, and backups rank highest.
5. **Attribute current state.** If ALB connection logs exist, run
   `toolkit/scripts/analyze-logs.sh` to capture the current `tls_keyexchange`
   distribution. If they do not, mark the baseline as missing rather than
   guessing.

## Output

Write a private `tls-inventory.md` table:

| Endpoint/hop | Data carried | Client + TLS stack | TLS terminator | Current group | Priority |
| --- | --- | --- | --- | --- | --- |

Also record unknowns with an owner. A hop is "upgraded" only after the
verification skill has observed the real client and server negotiate a hybrid
group.

## Boundaries

- Do not change listeners, policies, security groups, or application code.
- Do not treat the presence of TLS 1.3 as evidence of ML-KEM.
- Check CloudFront separately: browser→CloudFront and CloudFront→origin are
different TLS connections.
