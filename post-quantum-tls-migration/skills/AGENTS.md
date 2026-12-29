# Skills guide

## Guide maintenance rules

- Keep this `Kavia.md` and `AGENTS.md` in this folder byte-identical, within **200 lines**.
- Return to the [use-case guide](../Kavia.md) for safety and correctness rules.

## Skills

- [TLS endpoint inventory](tls-endpoint-inventory.md): read-only review of code and AWS state; writes a private inventory.
- [Hybrid PQ TLS rollout](hybrid-pq-tls-rollout.md): applies the listener policy to one approved listener through IaC.
- [Verify PQ negotiation](verify-pq-negotiation.md): probes, client matrix and log distribution; the gate for any rollout.
- [Skill index](README.md): one table row per guide; keep it in step with this folder.

## Rules for editing a skill

- Keep each guide to one task with a clear trigger, procedure, output and boundaries.
- Inventory is read-only. Verification probes and reads results; enabling connection logs is a separate, approved change.
- Only the rollout skill changes a listener policy.
- Rollout needs an approved inventory row, an IaC diff and a recorded rollback value.
- State the listener policy explicitly and show the previous value for rollback.
- Treat the verification result as the gate: pass, blocked, or pending evidence.
- Keep populated outputs, inventories and logs in the private project, not in this repository.
- Name scripts by their path under `toolkit/scripts/`; `tests/check-docs.sh` checks that they exist.

## Boundaries every skill keeps

- Do not rotate or reveal credentials; hand exposed secrets to the credential owners.
- Do not change certificates, target groups or backend TLS in the rollout skill.
- Do not claim an upgrade from configuration alone; require an observed negotiated group.
- Keep CNSA 2.0 as a separate profile with its own verification pass.
