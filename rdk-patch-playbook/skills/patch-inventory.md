# Inventory a Yocto patch series

**Use when:** a downstream layer, machine configuration or release changes. Inputs: layer SHA, machine, active recipes and supplied patch set. Work read-only in the private source workspace. Do not decide which functionality is obsolete yet.

1. On the initialized build host use `bitbake-layers show-appends` to find active recipe appends. Inspect the effective `SRC_URI` from `bitbake -e <recipe>` for the selected machine. Inspect locally: do not upload an entire environment dump. If no build environment is available, label the recipe interpretation provisional.
2. Match each selected patch to its layer path and position. Record the component source revision separately. Distinguish selected, conditional, unreferenced and missing files; never silently discard a supplied patch. A filename prefix is not authoritative order.
3. Assign stable IDs and group dependencies (for example a producer and its consumer). Reconcile supplied versus accounted-for counts, without double counting a patch selected by multiple recipes. If counts differ, give the discrepancy to the owner.

**Prompt:** “Inventory this layer at the pinned revision for `<machine>`. Return only new or changed ledger rows, including recipe, order, dependencies and selection evidence. Mark unresolved overrides unknown. Do not port or retire anything.”

## Summary

| Topic | Summary |
| --- | --- |
| Input | Pinned layer and effective machine configuration. |
| Evidence | Effective recipe selection, not filename order. |
| Exit | Every supplied patch accounted for or discrepancy recorded. |
