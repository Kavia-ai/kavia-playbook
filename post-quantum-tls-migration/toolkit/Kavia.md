# Toolkit guide

## Guide maintenance rules

- Keep this `Kavia.md` and `AGENTS.md` in this folder byte-identical, within **200 lines**.
- Put script-level rules in the [scripts guide](scripts/Kavia.md), not here.
- Return to the [use-case guide](../Kavia.md) for scope, safety and verification rules.

## What lives here

- `scripts/`: idempotent bash steps that build, probe, measure and tear down the sandbox.
- `tests/`: offline tests and fixtures that run without AWS credentials.
- `docs/`: [runbook](docs/runbook.md) and [production notes](docs/production-notes.md).
- `iac/`: [CLI, CloudFormation and Terraform snippets](iac/alb-pq-listener.md) for the listener policy.
- `config/`: `Dockerfile.openssl35` for the OpenSSL 3.5 helper image; `state.env` is generated.
- `reports/`: generated evidence; ignored by git except `.gitkeep`.

## Run order

- Configure `.env` from `.env.example`, then run `preflight.sh`.
- Build with `setup-network.sh`, `setup-cert.sh`, `setup-alb.sh` and `setup-logging.sh`.
- Verify with `verify-tls.sh`, `client-matrix.sh` and `analyze-logs.sh`.
- Remove everything with `teardown.sh`; run it with `--dry-run` first.
- Each script is safe to re-run; state is kept in `config/state.env`.

## Safety rules

- Run the toolkit only against a sandbox AWS account, never a production account.
- `GUARD_PROD_ACCOUNTS` must list production account IDs; an empty list is refused.
- Only reuse, modify or delete resources tagged `ManagedBy=pq-tls-toolkit` and `Project=<TAG_PROJECT>`.
- Do not run the toolkit or change AWS resources while only editing guides.
- A migration changes one listener at a time; production needs explicit per-listener approval.
- Rotation of exposed credentials is out of scope; hand it to the credential owners.

## Configuration rules

- `.env` is local and ignored; `.env.example` documents every variable.
- Add a variable to `.env.example` with its purpose and a safe default or placeholder.
- The VPC range `10.99.0.0/16` avoids Kavia network ranges; change it only knowingly.
- The sandbox security group opens tcp/443 to the internet; it is a throwaway pattern.
- Do not commit `.env`, `config/state.env`, `config/*.key`, `config/*.crt` or `reports/`.
- Keep account IDs, hostnames, credentials and key values out of every committed file.

## Tests

- `tests/test-analyze.sh` checks the log analyzer against `tests/conn_log_sample.log`.
- `tests/test-safety.sh` checks the fail-closed guard and the ownership-tag logic.
- `tests/check-docs.sh` checks script references in prose, workflow and skill frontmatter, and the `Kavia.md`/`AGENTS.md` pairs.
- Change a fixture count and its expected assertions together.
- Prove a probe can fail: the hybrid-only probe must fail against a classical endpoint.

## Verification before a pull request

- Run from this folder: `bash tests/test-analyze.sh`, `bash tests/test-safety.sh` and `bash tests/check-docs.sh`.
- Run `shellcheck -S error scripts/*.sh tests/*.sh` and `bash -n` on every changed script.
- CI repeats these checks in `.github/workflows/playbook-ci.yml` at the repository root.
- Live AWS probes need a sandbox account and run on demand from the [runbook](docs/runbook.md).
- Read the [production notes](docs/production-notes.md) before applying anything beyond the sandbox.

## Documentation rules

- Keep the runbook command-for-command in step with the scripts.
- Keep numbers in production notes tied to a source or a measured run.
- Use `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` as the general rollout policy.
- Describe backend hops separately: the listener policy does not upgrade ALB-to-target TLS.
