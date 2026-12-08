# Compare two vanilla RDK-B releases

**Use when:** the team starts a migration or either baseline changes. Produce a reusable private brief about upstream changes; do not decide individual patch outcomes here.

1. Pin both vanilla manifest revisions or equivalent checkout records. For each in-scope recipe, map old and new repository, component path and commit. Record machine/configuration scope. If a component moved, show how its replacement was identified; mark unverified mappings unknown.
2. Inspect pinned recipes, component code, interfaces, defaults and configuration. Look for additions, removals, changes in ownership, event ordering and observable behavior. Use local Git where available; read each checkout independently if histories differ. Release notes can suggest where to look but do not substitute for source evidence.
3. Record differences that affect migration decisions using the table below. Distinguish **observed change** from **possible impact**. Where source is missing, name the gap and owner rather than assuming a removal. Save the brief privately under the baseline pair and link it from the batch record. Recheck affected entries when either pin changes.

| Component / concern | Old ref + path/symbol | New ref + path/symbol | Observed difference | Possible impact / next check | Confidence or gap |
| --- | --- | --- | --- | --- | --- |
| `<component>` | | | | | |

**Prompt:** “Compare the vanilla releases in `<old manifest>` and `<new manifest>` for `<components/machine>`. Produce a brief with references on both sides, changes that matter to engineers, and unresolved questions. Do not classify, retire or port downstream patches.”

## Summary

| Topic | Summary |
| --- | --- |
| Unit | One reusable brief per pinned baseline pair and scope. |
| Evidence | Cite both sides and separate observed change from inferred impact. |
| Boundary | Per-patch fitment still requires the downstream intent and target behavior. |
