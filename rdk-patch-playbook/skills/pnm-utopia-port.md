# Port an approved LAN behavior

**Use when:** the component owner has approved a **can be ported** row, or explicitly approved a design revision for a **needs redesign** row. Bring pinned target, original IDs, criteria and any consolidation decision. A recommendation alone is not authority to implement.

1. Trace the setting from data model or provisioning entry to its runtime consumer. Confirm the approved interface still applies. Check cold start and reconfiguration separately; for DHCP observe what the client actually receives. If a new ownership or interface decision appears, stop and use `redesign-patch`.
2. On a private feature branch make the smallest change preserving the approved contract. In an authorized Yocto workspace `devtool modify <recipe>` can expose patched source. Commit intended edits and use the project's reviewed patch-export procedure. Check recipe order, machine overrides and unrelated generated changes. Combine only approved members; link the resulting change to each original ID.
3. Give the approved builder the layer commit, component revisions, machine, recipe and expected tests. Record patch/compile result and image ID. A diff is not a build result. Stop on missing dependencies or build failure; do not infer a device pass.

**Prompt:** “Implement only the approved behavior for `<IDs>` at `<target SHA>`. Verify the approval, report changed paths, link each ID to the patch, and return the build handoff. Mark unexecuted checks not run.”

## Summary

| Topic | Summary |
| --- | --- |
| Gate | Check the fitment or design approval appropriate to the route. |
| Scope | Preserve the agreed behavior and trace each original ID. |
| Output | Reviewable target patch and build evidence or a blocked handoff. |
