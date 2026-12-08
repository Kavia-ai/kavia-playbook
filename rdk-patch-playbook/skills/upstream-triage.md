# Assess whether a downstream patch still fits the target

**Use when:** the ledger identifies a selected recipe, old vanilla component, ordered downstream change and new vanilla target. Work read-only. A clean apply, conflict or similar symbol name does not establish behavioral equivalence.

1. Read old source and the downstream change in patch order. State the contract: precondition, trigger, expected observation and ordering. Compare a layer patch with its component source, not just another layer commit.
2. Use local Git in each authorized component checkout: `git show <revision>:<path>`. If both objects share a history, use `git diff --find-renames <old> <new> -- <path>` and targeted `git log -S <symbol> -- <path>`. Trace moved callers, startup vs live updates, defaults, error paths and machine conditions. Record immutable path/symbol references on both sides.
3. Apply the decision rules below. Record a test that could disprove the recommendation. Preserve reasons such as upstream equivalence, duplicate coverage or owner-confirmed obsolete requirement, not just a label.

| Outcome | Evidence needed | Route after owner review |
| --- | --- | --- |
| No longer required | Same observable requirement is met under the relevant conditions, covered by another identified change, or explicitly withdrawn by its owner. | Record evidence and close. Link any covering change; verify its dependency before closure. |
| Can be ported | A required behavior is missing, but the target has a compatible contract; a bounded change can supply it without a new interface or ownership decision. | Port only the missing behavior. |
| Needs redesign | Behavior is still required, but the old contract, component boundary or lifecycle no longer fits. | Document the mismatch; obtain approval of the target design before implementation. |

If any deciding fact is missing, **do not choose an outcome**. Set status to pending evidence and record the missing fact, owner and next check. Keep proposed consolidation separate from the per-ID outcome.

**Prompt:** “Assess `<ID>` without changing code. Show the observable difference, old/downstream/target evidence, outcome and reason, acceptance criterion and review status. If undecidable, name the evidence needed instead.”

## Summary

| Topic | Summary |
| --- | --- |
| Method | Trace a behavior through pinned source, not patch text alone. |
| Decision | Distinguish a bounded port from a design decision. |
| Unknown | Leave the outcome open until the missing fact is established. |
