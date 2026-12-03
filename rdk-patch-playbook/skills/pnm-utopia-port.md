# Port an approved LAN behavior

**Use when:** an engineer has approved a `port` or `adapt` decision with an acceptance criterion and dependency group. Use a private feature branch at the pinned target. Do not port the whole patch series or change unrelated gateway defaults.

1. Trace the setting from its provisioning/data-model entry to the runtime consumer or service. Identify whether the target still uses the old interface. For initialization changes, check both cold start and reconfiguration; for DHCP, check what the client actually receives.
2. Implement the smallest change preserving the approved contract. Follow the project's layer conventions. In an authorized Yocto workspace `devtool modify <recipe>` can expose patched source for development; commit the intended edits and use the project's reviewed patch-export procedure. Check recipe order, machine overrides and the final diff for unrelated generated changes.
3. Hand the layer commit, component revisions, machine, recipe and expected test to the approved builder. Record its patch/compile result and image ID. A source diff is not a build result. Stop on missing dependencies or build failure; do not claim a device pass.

**Prompt:** “Implement the approved behavior for `<IDs>` on `<target SHA>` only. Return changed paths, why each is needed, the build handoff and the testable client behavior. Keep unexecuted checks marked not run.”

## Summary

| Topic | Summary |
| --- | --- |
| Gate | Approved decision and acceptance criterion. |
| Scope | One behavior or inseparable dependency group. |
| Output | Reviewable diff and traceable build or blocked handoff. |
