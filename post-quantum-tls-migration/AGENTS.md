# Post-quantum TLS migration use case guide

## Guide maintenance rules

- Keep each `Kavia.md` and the `AGENTS.md` beside it byte-identical.
- Keep every guide within **200 lines**; keep this root guide to rules and navigation.
- Put detail in the nested guide that owns it and link to that guide from here.
- Use relative links and check that each destination exists.
- Update the owning guide and both copies together when a contract changes.
- Scripts, workflows and configuration are authoritative over any guide.

## Purpose and scope

- This use case assesses and migrates AWS Application Load Balancer listeners to hybrid
  post-quantum TLS (ML-KEM) and proves the result with evidence.
- It ships three skills, two Kavia workflows and a bash toolkit; it has no application code.
- Install it into a customer project as described in [the use-case README](README.md).
- Prerequisites and sandbox setup are in [getting started](getting-started.md).

## Skills

- Each skill lives at `skills/<name>/SKILL.md` with `name` and `description` frontmatter.
- Inventory is read-only, rollout changes one approved listener, verification gates every change.
- See [skills guide](skills/Kavia.md) for the skill list, editing rules and TLS correctness rules.

## Workflows

- [Readiness assessment](.kavia/workflows/assess-pq-tls-readiness.md) is read-only.
- [Migration](.kavia/workflows/migrate-pq-tls.md) canaries one listener, then rolls out in approved waves.
- Each workflow keeps a YAML header with `name` and `description`.

## Toolkit

- `toolkit/` holds the runnable scripts, offline tests, runbook and IaC snippets.
- Run it only against a sandbox account; `GUARD_PROD_ACCOUNTS` must be set.
- See [toolkit guide](toolkit/Kavia.md) for safety, configuration and verification rules.
- See [scripts guide](toolkit/scripts/Kavia.md) for script conventions and portability.

## Evidence and secrets

- `examples/sandbox-evidence/` keeps sanitized results; see [evidence notes](examples/sandbox-evidence/README.md).
- Never commit credentials, account IDs, hostnames, `.env`, `config/state.env` or generated `reports/`.

## Change discipline

- Keep changes focused; preserve script names, flags and report formats that skills reference.
- When a script path changes, update the skills, workflows and docs that name it.
- Run the checks in the [toolkit guide](toolkit/Kavia.md) before opening a pull request.
