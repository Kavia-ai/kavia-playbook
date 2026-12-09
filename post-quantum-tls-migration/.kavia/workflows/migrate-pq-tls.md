---
name: migrate-pq-tls
description: Canary the AWS hybrid post-quantum listener policy on one approved ALB, verify negotiation, then roll out in reviewed waves.
---
# Migrate to hybrid post-quantum TLS

Use the hybrid PQ TLS rollout and verify PQ negotiation guides. Work one
listener at a time. Assessment must exist first (`assess-pq-tls-readiness`);
never start from an unmeasured inventory.

| Stage / role | Action | Output and gate |
| --- | --- | --- |
| 1. Plan / engineer + owner | Pick the canary listener from the readiness report. Confirm its IaC path, current policy, CloudFront/target-hop implications and rollback value. | Approved canary with IaC diff/PR and rollback recorded. No production change without explicit approval for that listener. |
| 2. Canary apply / engineer | Apply `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` through IaC (or DuploCloud where managed). Read the policy back from the API. | One listener on the hybrid policy; API read-back matches; rollback value stored. |
| 3. Verify / KAVIA | Run the verification guide: positive, fallback, TLS 1.2, client matrix direct and via proxy, negative control. | Verification report. Hybrid-only probe and fallback pass; no hybrid-capable client fails. Stop on any blocker. |
| 4. Observe / engineer | Keep connection logs on; run `toolkit/scripts/analyze-logs.sh` after real traffic accumulates (at least several days). | `tls_keyexchange` distribution and handshake latency by client population; remaining classical fallbacks listed. |
| 5. Rollout waves / owner | Approve each next listener. Repeat stages 2–4 per wave. | Rollout log with listener, approver, verification report and observed distribution. |
| 6. Close / engineer | Record final state per hop: upgraded, classical-only with reason, or pending evidence. Note follow-on hops (backend/S3/KMS/databases). | Migration report. Nothing silently skipped; unverified hops stay open. |

Start prompt: “Migrate ALB `<name>` in `<account/region>` to hybrid post-quantum TLS using the approved plan. Apply only this canary listener, run the verification guide, and stop for review before any further listener.” If a verification blocker appears, restore the previous policy and record the evidence. A policy change is not evidence of client readiness; observed negotiation is.

## Summary

| Topic | Summary |
| --- | --- |
| Question | Can this listener move to the hybrid policy without breaking real clients? |
| Accounting | One reviewed record per listener, with probe and log evidence. |
| Gate | Canary only until verified; each further wave needs explicit approval. |
