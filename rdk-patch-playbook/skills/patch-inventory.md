# Inventory a Yocto patch series

**Use when:** a downstream layer, machine or release changes. Bring the layer SHA, machine, recipes and supplied patch set. Work read-only; do not decide fitment during inventory.

1. On the initialized build host, use `bitbake-layers show-appends` and inspect effective `SRC_URI` from `bitbake -e <recipe>` for the selected machine. Do not upload full environment dumps. Without the build environment, mark selection provisional.
2. Match each patch to its recipe, layer path and effective position. Record component revision separately. Distinguish selected, conditional, unreferenced and missing files. Filename prefixes do not establish order.
3. Assign stable IDs and record prerequisite IDs. Reconcile distinct supplied IDs to ledger rows; a patch selected by two recipes is not two patches. Raise discrepancies instead of silently dropping rows.
4. Separately flag **consolidation candidates**: changes associated with one feature or ticket that might be delivered as one target patch. Record candidate group ID, original members, rationale, dependencies, order and constraints against combining. A shared ticket is a lead, not approval. Let assessment establish each member's intent and criterion before the owner accepts or rejects grouping.

**Prompt:** “Inventory `<layer SHA>` for `<machine>`. Return changed rows, effective order, prerequisites, candidate consolidation groups and count discrepancies. Do not combine patches or decide fitment.”

## Summary

| Topic | Summary |
| --- | --- |
| Evidence | Use effective machine-specific selection. |
| Accounting | One stable row per supplied ID. |
| Grouping | Record prerequisites separately from proposed consolidation. |
