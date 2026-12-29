# Skills guide

## Guide maintenance rules

- Keep this `Kavia.md` and `AGENTS.md` in this folder byte-identical, within **200 lines**.
- Return to the [use-case guide](../Kavia.md) for safety and correctness rules.

## Skills

- [TLS endpoint inventory](tls-endpoint-inventory/SKILL.md): read-only review of code and AWS state; writes a private inventory.
- [Hybrid PQ TLS rollout](hybrid-pq-tls-rollout/SKILL.md): applies the listener policy to one approved listener through IaC.
- [Verify PQ negotiation](verify-pq-negotiation/SKILL.md): probes, client matrix and log distribution; the gate for any rollout.
- [Skill index](README.md): one table row per skill; keep it in step with this folder.

## Skill file layout

- Each skill lives at `skills/<skill-name>/SKILL.md`.
- Start every `SKILL.md` with frontmatter holding `name` and `description`.
- `name` equals the folder name; `description` says what the skill does and when to use it.
- `tests/check-docs.sh` fails when a `SKILL.md` has no frontmatter or a mismatched name.
- Link between skills with relative paths, for example `../verify-pq-negotiation/SKILL.md`.

## Rules for editing a skill

- Keep each skill to one task with a clear trigger, procedure, output and boundaries.
- Inventory is read-only. Verification probes and reads results; enabling connection logs is a separate, approved change.
- Only the rollout skill changes a listener policy.
- Rollout needs an approved inventory row, an IaC diff and a recorded rollback value.
- State the listener policy explicitly and show the previous value for rollback.
- Treat the verification result as the gate: pass, blocked, or pending evidence.
- Keep populated outputs, inventories and logs in the private project, not in this repository.
- Name scripts by their path under `toolkit/scripts/`; `tests/check-docs.sh` checks that they exist.

## Correctness rules

- Set the listener `SslPolicy` explicitly; CLI and IaC defaults are `ELBSecurityPolicy-2016-08`.
- TLS 1.3 alone is not evidence of ML-KEM; read the negotiated group or `tls_keyexchange`.
- A hop counts as upgraded only after the real client and server are observed negotiating hybrid.
- Classical fallback by an older client is expected data, not a failure.
- Check whether CloudFront fronts the ALB; its two TLS connections are separate hops.
- CNSA 2.0 (ML-KEM-1024) is a separate deployment profile, not a tweak to the general policy.

## Boundaries every skill keeps

- Do not rotate or reveal credentials; hand exposed secrets to the credential owners.
- Do not change certificates, target groups or backend TLS in the rollout skill.
- Do not claim an upgrade from configuration alone; require an observed negotiated group.
