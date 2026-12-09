---
name: assess-pq-tls-readiness
description: Inventory TLS endpoints and baseline post-quantum readiness for an AWS account without changing infrastructure.
---
# Assess post-quantum TLS readiness

Work read-only. Use the TLS endpoint inventory and verify PQ negotiation guides.
Produce a private inventory and baseline report; do not change listeners,
security groups, application code, or IAM.

| Stage / role | Action | Output and gate |
| --- | --- | --- |
| 1. Preflight / engineer | Confirm the AWS account, region, credentials and `GUARD_PROD_ACCOUNTS` in `toolkit/.env`. Run `scripts/preflight.sh`. | Green preflight. Stop if the profile resolves to a guarded production account. |
| 2. Inventory / KAVIA + engineer | Apply the TLS endpoint inventory guide to the codebase and read-only AWS APIs. | `tls-inventory.md` with every TLS hop, client stack, terminator, data sensitivity and current group. Unknowns carry an owner. |
| 3. Baseline / KAVIA | If connection logs exist, run `toolkit/scripts/analyze-logs.sh`; otherwise mark the baseline missing and propose enabling logs. | `tls_keyexchange` distribution and handshake latency, or an explicit evidence gap. |
| 4. Report / engineer | Summarize hybrid-capable clients, classical fallback clients, high-value hops, and a candidate canary listener. | Readiness report with a recommended canary and open questions. Stop for owner review. |

Start prompt: “Assess post-quantum TLS readiness for AWS account `<account>` in `<region>`. Use the installed TLS endpoint inventory and verification guides. Work read-only and write the private inventory and readiness report. Stop for review.” Re-run the baseline if the account or client mix changes. Keep evidence gaps visible rather than inferring them.

## Summary

| Topic | Summary |
| --- | --- |
| Question | Which TLS hops exist, and which clients already negotiate hybrid key exchange? |
| Accounting | One row per hop, including unknown and unmeasured hops. |
| Gate | No infrastructure changes. A recommended canary advances only after owner review. |
