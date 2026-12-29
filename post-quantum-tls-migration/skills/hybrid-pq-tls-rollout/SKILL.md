---
name: hybrid-pq-tls-rollout
description: Apply the AWS hybrid post-quantum listener policy to one approved ALB listener through infrastructure-as-code, with an explicit policy value and a rollback path. Use when an inventory row is approved for a listener-policy change.
---
# Hybrid PQ TLS rollout

Apply the AWS hybrid post-quantum listener policy to one approved ALB listener
through the customer's infrastructure-as-code, with an explicit policy value
and a rollback path. Start with one canary listener. Do not touch production
listeners without explicit approval for that listener.

## When to use

- An inventory row is approved for a listener-policy change.
- A staging/canary ALB should move to hybrid post-quantum TLS.

## Procedure

1. **Confirm the target.** Use the inventory to identify the ALB, listener,
   account, region, and whether CloudFront fronts it. If CloudFront terminates
   the public TLS, the listener policy alone does not protect the browser hop;
   record that as separate work.
2. **Set the policy explicitly in IaC.** The recommended compatibility policy
   is `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`:
   - Terraform: `ssl_policy = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"` on
     `aws_lb_listener`.
   - CloudFormation: `SslPolicy: ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` on
     `AWS::ElasticLoadBalancingV2::Listener`.
   - CLI: `aws elbv2 modify-listener --listener-arn <arn> --ssl-policy
     ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`.
   - DuploCloud-managed environments: make the change through DuploCloud (or
     coordinate with the platform owner) so the next sync does not revert it.
   Console-created listeners already default to this policy; CLI/CloudFormation/
   CDK-created listeners do not.
3. **Open a diff, not a surprise.** Show the IaC diff or PR before applying.
   Record the previous policy as the rollback value. Do not modify target
   groups, backend protocols, or certificates in this step.
4. **Apply the canary.** After approval, apply to the single canary listener.
   Read the policy back from the API to confirm it matches.
5. **Hand off to verification.** Run the
   [verification guide](../verify-pq-negotiation/SKILL.md) against the canary before
   any further listener is considered.
6. **Roll out in waves.** For each subsequent listener, repeat steps 2–5 with
   the same review. Keep connection logs enabled for at least several days so
   the hybrid-vs-classical distribution is measured on real traffic.

## Rollback

Restore the previous `SslPolicy` value in IaC and re-apply. The policy change
affects new connections only; existing sessions continue until reconnect.

## Output

- IaC diff/PR (or DuploCloud change record) with old and new policy values.
- API read-back of the applied policy.
- Verification report from the verification skill.
- Rollout log: listener, timestamp, approver, verification result.

## Boundaries

- One listener at a time; production requires explicit per-listener approval.
- Do not change certificates, target groups, or backend TLS in this skill.
- CNSA 2.0 (ML-KEM-1024) is a separate deployment profile with dedicated
  interop policies; do not substitute it for the general hybrid policy.
