# Migrate an ALB to hybrid post-quantum TLS with KAVIA

Use this use case to prove and roll out hybrid post-quantum TLS (ML-KEM) on AWS
Application Load Balancers, and to measure which clients still fall back to
classical TLS. The core artifact is the `toolkit/` — idempotent scripts that
stand up an isolated sandbox, verify the negotiated key-exchange group, and
analyze ALB connection logs. The skills turn that toolkit into a customer
migration: inventory TLS endpoints, baseline the current state, canary one
listener, verify, then roll out with evidence.

AWS supports ML-KEM on ALB through the
`ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` listener policy. TLS 1.3 clients
that can negotiate a hybrid group (`X25519MLKEM768`, `SecP256r1MLKEM768`,
`SecP384r1MLKEM1024`) get post-quantum key exchange; everything else keeps
working unchanged. A hop counts as upgraded only after verifying what the real
client and server negotiate — TLS 1.3 alone proves nothing about ML-KEM.

## Try it without installing the playbook

Attach the [verification skill](skills/verify-pq-negotiation/SKILL.md) and the
[analyzer fixture](toolkit/tests/conn_log_sample.log) to a KAVIA session and
ask: “Which connections in this log used hybrid post-quantum key exchange? Do
not save a skill, run scripts, or change any infrastructure.” Check: three
`X25519MLKEM768`, one `SecP256r1MLKEM768`, two classical `X25519`, one
`secp256r1`, six TLS 1.3 and one TLS 1.2.

## Install in your private project

Open the consuming project in VS Code, sign in to the
[KAVIA extension](https://marketplace.visualstudio.com/items?itemName=kavia-ai.kavia-chat),
and paste this in the **Task** tab:

```text
Set up the post-quantum TLS migration playbook in my current project from:
https://github.com/Kavia-ai/kavia-playbook/tree/main/post-quantum-tls-migration
Read the use-case README and skills/README.md. Install each skill folder linked by the skill table as one reusable project skill, preserving its SKILL.md frontmatter and instructions. Install every Markdown workflow from the use case's .kavia/workflows/ into .kavia/workflows/ at my project root, preserving filenames, YAML headers and contents.
Skip identical items, ask before replacing different ones, and leave unrelated files alone. Perform setup only. Do not run any skill or workflow, execute the toolkit, or change infrastructure. Report newly created, already present/skipped, and unresolved items by name. Reconcile the report with both source inventories; identify unreadable sources or items not discoverable after setup.
```

Choose **Project** if asked for scope. If the source cannot be read, provide
the downloaded use-case folder, including its hidden `.kavia/workflows/`
directory. Verify separately in the Task tab:

- “List the skills available in this project without running them.” Compare
  with the three skills in the [skill index](skills/README.md).
- “List the workflows available in this project without running them.” Look
  for `assess-pq-tls-readiness` and `migrate-pq-tls`.

## Your first project run

1. Complete the [prerequisites](getting-started.md): sandbox AWS credentials,
   IAM permissions, and an OpenSSL 3.5+ path (native or the toolkit's Docker
   helper). Set `GUARD_PROD_ACCOUNTS` in `toolkit/.env` to your production
   account IDs so the scripts refuse to touch production.
2. In the Task tab ask: “Use `assess-pq-tls-readiness` for my AWS account.
   Inventory TLS endpoints and establish the current key-exchange baseline. Do
   not change any listener.” Review the inventory and baseline report.
3. For an approved canary ask: “Use `migrate-pq-tls` for ALB `<name>` in
   `<account/region>`. Apply the hybrid policy through our IaC and run the
   verification guide. Stop for review before any further listener.”

## Safety

- Preflight, the setup scripts and teardown hard-fail when the CLI profile
  resolves to any account listed in `GUARD_PROD_ACCOUNTS`, and refuse to run
  when the list is empty. Set it before running anything
  (`ALLOW_EMPTY_GUARD=1` overrides it deliberately).
- The scripts only reuse, modify or delete resources tagged
  `ManagedBy=pq-tls-toolkit` and `Project=<TAG_PROJECT>`.
- The sandbox security group opens tcp/443 to the internet and uses a
  self-signed certificate in ACM. It is a throwaway verification environment,
  not a production pattern.
- The experiment costs about one ALB-hour plus S3 pennies. Run
  `toolkit/scripts/teardown.sh` when finished.

## Summary

| Topic | Summary |
| --- | --- |
| Setup | Three skills and two workflows; installation does not execute them. |
| Assessment | Inventory every TLS hop; measure `tls_keyexchange` before changing anything. |
| Delivery | Canary one listener through IaC, verify the negotiated group, then roll out with approval gates. |
| Evidence | Probe results, client matrix, and connection-log distribution per environment. |
