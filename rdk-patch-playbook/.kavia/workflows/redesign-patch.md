---
name: redesign-patch
description: Turn a reviewed architectural mismatch into an owner-approved target design before a patch is implemented.
---
# Redesign a patch for the target architecture

Start only with reviewed **needs redesign** rows, pinned inputs and acceptance criteria. This workflow produces a design decision, not source code. Keep its record beside the private patch ledger.

| Stage / role | Inputs and action | Output and gate |
| --- | --- | --- |
| 1. Explain the mismatch / engineer + KAVIA | Compare the original behavior and downstream intent with the target interface, component ownership or event ordering. For a group, confirm approved membership and prerequisites. | Cite old and target locations, affected IDs, constraints and what a direct port would break. If evidence is missing, return the row for assessment. |
| 2. Propose a design / engineer | Describe where the behavior belongs on the target, inputs and outputs, affected consumers, ordering, alternatives and risks. Map a testable acceptance criterion to each original ID. | Versioned private design proposal with scope, validation and rollback approach. No implementation in this stage. |
| 3. Decide / component owner | Review the exact proposal revision, target revision and criteria. Approve, request revision or reject with reason. | Record owner, decision and design reference in the ledger. **Stop before implementation unless the owner explicitly approves the design.** Silence or approval of assessment is not design approval. |
| 4. Handoff / engineer | For an approved design only, pass the signed-off scope, target revision, member IDs and acceptance criteria to `port-and-validate`. | The existing workflow handles implementation, build, device and Automatics checks. Reopen design review if the target, interface or scope changes. |

Start prompt: “Prepare a target design for reviewed IDs `<IDs>` at `<target revision>`. Link the proposal to the ledger, list decisions the owner must make, and stop for approval. Do not edit source.”

## Summary

| Topic | Summary |
| --- | --- |
| Trigger | A required behavior cannot be carried over within the existing target contract. |
| Gate | The component owner approves a specific design revision. |
| Handoff | Reuse the normal port and validation path after approval. |
