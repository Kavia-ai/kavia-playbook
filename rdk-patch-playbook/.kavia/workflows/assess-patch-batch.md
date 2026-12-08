---
name: assess-patch-batch
description: Assess downstream patch behavior against a pinned vanilla target and record a reviewed route for each original ID.
---
# Assess a patch batch

Work in the private project, one dependency group at a time. Use the patch inventory and upstream triage guides. Update the private Markdown ledger as findings become available; do not edit source, build or deploy during assessment.

| Stage / role | Action | Output and gate |
| --- | --- | --- |
| 1. Preflight / engineer | Resolve old vanilla component source, ordered downstream layer and new vanilla target for the manifest, machine and recipe. Check manifest-to-component revisions and access. | Pinned inputs per component. Mark affected IDs pending with missing evidence and an owner. |
| 2. Inventory / engineer + KAVIA | Reconcile all supplied IDs against effective recipe selection and dependencies. Flag possible same-feature or same-ticket groups separately from prerequisites. | One ledger row per original ID; list discrepancies and proposed group membership. |
| 3. Assess patch fitment / KAVIA | Derive intended behavior from old source plus downstream changes. Trace the same event, conditions and observable result on the target. A release brief is a lead, not proof. | For each evidenced row recommend **no longer required**, **can be ported**, or **needs redesign**. Cite pinned evidence, reason and acceptance criterion. If insufficient, leave outcome blank and status pending evidence. |
| 4. Review / component owner | Review each outcome. For a proposed consolidation check shared behavior, dependencies, ordering and criteria per member; approve or reject grouping explicitly. | Record reviewer, status and group decision. Close approved retirements; send approved direct ports to `port-and-validate` and architectural changes to `redesign-patch`. Approval of fitment is not approval of a design. |

Start prompt: “Assess IDs `<IDs>` for manifest `<M>`. Update only their private ledger records. Return changed rows, candidate groups, remaining count discrepancies and blockers. Stop for review.” Reassess affected rows if inputs change. Keep failed or superseded decisions traceable.

## Summary

| Topic | Summary |
| --- | --- |
| Question | Does vanilla target behavior already meet the original requirement? |
| Accounting | Preserve every original ID, even if a combined change is proposed. |
| Gate | Evidence gaps pause a row; only reviewed decisions advance. |
