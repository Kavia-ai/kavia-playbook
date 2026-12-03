---
name: assess-patch-batch
description: Assess one pinned group of downstream patches and produce reviewed migration decisions without editing source.
---
# Assess a patch batch

Run in the private engineering workspace. Bring the baseline manifest, layer, component checkouts, ledger and the patch-inventory and upstream-triage guides. Limit context to one dependency group. Use record IDs instead of repeating full logs.

## Stages

| Stage / role | Inputs and action | Output and gate |
| --- | --- | --- |
| 1. Inventory / engineer + KAVIA | Resolve recipe selection, machine constraints and order for the supplied group. | Private ledger rows. Stop on missing patches or unverified machine selection affecting the decision. |
| 2. Compare / KAVIA | Use pinned original source, downstream change and target. Inspect changed behavior and minimal Git excerpts; optionally look up exact refs with GitHub MCP or gh. | One recommendation, source references and acceptance criterion per ID. Label unknowns rather than inferring equivalence. |
| 3. Review / component owner | Check behavioral evidence and dependencies. Approve, correct or request further evidence. | Reviewer and status in ledger; approved port/adapt rows enter backlog. No code edits in this workflow. |

Start prompt: “Assess batch `<IDs>` against manifest `<M>`. Return changed ledger rows and blockers only. Stop for human review.” Resume blocked rows only after obtaining the missing evidence. Reassess if any pinned input changes.

## Summary

| Topic | Summary |
| --- | --- |
| Trigger | New baseline or unassessed dependency group. |
| Output | Traceable reviewed decisions. |
| Stop | No implementation during assessment. |
