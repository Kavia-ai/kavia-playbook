# Migrate an RDK-B patch series with KAVIA

For each downstream patch, ask: **Does the new vanilla release already provide the behavior this patch was written to deliver?** Success means accounting for every supplied patch, not reapplying every patch. The running example concerns PNM/Utopia LAN behavior, a 26Q2 target and proposed Banana Pi validation. Substitute your own releases, recipes and board.

## Try it without installing the playbook

Attach the [fitment guide](skills/upstream-triage.md) and only the **Read the three inputs** table from the [fictional DHCP exercise](examples/dhcp.md). Ask: “Which fitment outcome applies? What duration would a client see on its first lease after cold start? Do not save a skill, change code or run tests.”

Check: the target supports live updates but starts at 3600 seconds instead of the persisted 7200. In this exercise the existing startup interface can take the persisted value: **can be ported**. Port only the missing startup behavior. These are expected values, not measurements.

## Install in your private project

Open the consuming project in VS Code, sign in to the [KAVIA extension](https://marketplace.visualstudio.com/items?itemName=kavia-ai.kavia-chat), and paste this in the **Task** tab:

```text
Set up the RDK patch playbook in my current project from:
https://github.com/Kavia-ai/kavia-playbook/tree/main/rdk-patch-playbook
Read the use-case README and skills/README.md. Create one reusable project skill per guide linked by the skill table, preserving its instructions. Install every Markdown workflow from the use case's .kavia/workflows/ into .kavia/workflows/ at my project root, preserving filenames, YAML headers and contents.
Skip identical items, ask before replacing different ones, and leave unrelated files alone. Perform setup only. Do not run any skill or workflow, edit application code, build images or access devices. Report newly created, already present/skipped, and unresolved items by name. Reconcile the report with both source inventories; identify unreadable sources or items not discoverable after setup.
```

Choose **Project** if asked for scope. If the source cannot be read, provide the downloaded use-case folder, including its hidden `.kavia/workflows/` directory. No special GitHub integration is required. Verify separately in the Task tab:

- “List the skills available in this project without running them.” Compare with the six guides in the [skill index](skills/README.md).
- “List the workflows available in this project without running them.” Look for `assess-patch-batch`, `redesign-patch`, and `port-and-validate`.

## Your first project run

1. Complete the [three-input preflight](getting-started.md) and make a private copy of the [migration records](templates/records.md). A [release differences brief](skills/release-differences.md) can help locate changed interfaces before assessing a batch.
2. In the Task tab ask: “Use `assess-patch-batch` for manifest `<M>` and IDs `<IDs>`. Use the relevant installed guides, update my private ledger, and stop for review.” See the [assessment stages](.kavia/workflows/assess-patch-batch.md).
3. Review each original ID, including any proposed consolidation. For architectural changes, use [redesign-patch](.kavia/workflows/redesign-patch.md) before implementation. For approved changes, use [port-and-validate](.kavia/workflows/port-and-validate.md).

```mermaid
flowchart TD
  A[Pin three inputs and inventory IDs] --> B[Assess patch fitment]
  B --> C{Evidence sufficient?}
  C -->|No| D[Record gap and owner]
  C -->|Yes| E{Owner reviews fitment and grouping}
  E -->|No longer required| F[Close original row with reason]
  E -->|Can be ported| G[Implement approved scope]
  E -->|Needs redesign| H[Document target design]
  H -->|Owner approves design| G
  G --> I[Build and validate against each criterion]
```

## Summary

| Topic | Summary |
| --- | --- |
| Setup | Six skills and three workflows; installation does not execute them. |
| Assessment | Keep one private ledger row per original ID, even when changes are combined. |
| Delivery | Implement only approved scope. Record actual build and test evidence, or a gap. |
