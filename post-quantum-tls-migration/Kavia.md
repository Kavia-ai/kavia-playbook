# Post-quantum TLS migration use case guide

## Guide maintenance rules

- Keep each `Kavia.md` and the `AGENTS.md` beside it byte-identical.
- Keep every guide within **200 lines**; move detail into the nested guide that owns it.
- Keep rules, safety constraints and navigation here, not manuals.
- Link nested guides with relative links and check that each destination exists.
- Update the owning guide and both copies together when a contract changes.
- Scripts, workflows and configuration are authoritative over any guide.

## Purpose and scope

- This use case assesses and migrates AWS Application Load Balancer listeners to hybrid
  post-quantum TLS (ML-KEM) and proves the result with evidence.
- It ships three skills, two Kavia workflows and a bash toolkit; it has no application code.
- Installation into a customer project is described in [the use-case README](README.md).
- Prerequisites and sandbox setup are in [getting started](getting-started.md).

## Layout

- `skills/`: guides that Kavia installs as project skills; see [skills guide](skills/Kavia.md).
- `.kavia/workflows/`: [readiness assessment](.kavia/workflows/assess-pq-tls-readiness.md) and
  [migration](.kavia/workflows/migrate-pq-tls.md) workflows, each with a YAML header.
- `toolkit/`: runnable scripts, tests, runbook and IaC snippets; see [toolkit guide](toolkit/Kavia.md).
- `examples/sandbox-evidence/`: sanitized results; see [evidence notes](examples/sandbox-evidence/README.md).

## Safety rules

- Run the toolkit only against a sandbox AWS account, never a production account.
- `GUARD_PROD_ACCOUNTS` must list production account IDs; an empty list is refused.
- Only reuse, modify or delete resources tagged `ManagedBy=pq-tls-toolkit` and `Project=<TAG_PROJECT>`.
- Never commit `.env`, `config/state.env`, keys, certificates or generated `reports/`.
- Keep account IDs, hostnames, credentials and key values out of every committed file.
- Examples under `examples/` stay sanitized with placeholders; do not paste raw output.
- A migration changes one listener at a time; production needs explicit per-listener approval.

## Correctness rules

- Set the listener `SslPolicy` explicitly; CLI and IaC defaults are `ELBSecurityPolicy-2016-08`.
- TLS 1.3 alone is not evidence of ML-KEM; read the negotiated group or `tls_keyexchange`.
- A hop counts as upgraded only after the real client and server are observed negotiating hybrid.
- Classical fallback by an older client is expected data, not a failure.
- CNSA 2.0 (ML-KEM-1024) is a separate deployment profile, not a tweak to the general policy.
- Check whether CloudFront fronts the ALB; its two TLS connections are separate hops.
- Rotation of exposed credentials is out of scope here; hand it to the credential owners.

## Change discipline

- Keep changes focused; preserve script names, flags and report formats that skills reference.
- When a script path changes, update the skills, workflows and docs that name it.
- Add a variable to `toolkit/.env.example` with its purpose and a safe default or placeholder.
- Keep skill guides and the [skill index](skills/README.md) in step; one row per guide.
- Do not run workflows, execute the toolkit or change AWS resources while editing guides.

## Verification before a pull request

- Run from `toolkit/`: `bash tests/test-analyze.sh`, `bash tests/test-safety.sh` and `bash tests/check-docs.sh`.
- Run `shellcheck -S error scripts/*.sh tests/*.sh` and `bash -n` on every changed script.
- CI repeats these checks in `.github/workflows/playbook-ci.yml` at the repository root.
- Live AWS probes need a sandbox account and run on demand from the [runbook](toolkit/docs/runbook.md).
- See [production notes](toolkit/docs/production-notes.md) before applying anything beyond the sandbox.
