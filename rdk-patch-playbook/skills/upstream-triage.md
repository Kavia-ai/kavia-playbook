# Decide whether an upstream port is needed

**Use when:** a private ledger row identifies the recipe, original component revision, downstream patch and target component revision. Do not implement in this stage.

1. Read the original source plus the downstream change. Describe the observable contract: precondition, event, expected result and any ordering constraints. For a raw patch in a layer, compare its hunks against the recipe's component source, not against another layer revision alone.
2. In an authorized checkout use `git show <original>:<path>` and `git show <target>:<path>`. If both objects exist in the same component repository, `git diff --find-renames <original> <target> -- <path>` narrows the search; inspect moved paths and callers separately. Use `git log -S <symbol> -- <path>` for targeted history. An optional GitHub MCP commit/file lookup or `gh api` lookup may supply a pinned reference. Never transfer private refs or snippets to a public fork for comparison.
3. Compare event ordering, defaults, error handling and hardware conditions. Classify as **already upstream**, **obsolete/duplicate**, **port**, **adapt**, **defer**, or **needs evidence**. A clean apply, conflict or similar commit message is not proof of equivalence. Unknown original revision? Record the missing input, not a confident retirement.
4. Return the smallest evidence set that lets a second engineer reproduce the decision: patch ID, pinned file/symbol on each side, behavioral difference, confidence, acceptance test and review status. Obtain owner approval for retirement or implementation.

**Prompt:** “Assess `<patch-id>` read-only. Explain what changes for a LAN client with versus without this patch. Cite the target code that implements or lacks that behavior. Return one ledger decision; if evidence is insufficient, name precisely what is missing.”

## Summary

| Topic | Summary |
| --- | --- |
| Method | Local Git first; GitHub MCP or gh for targeted lookups. |
| Standard | Compare behavior, not textual similarity. |
| Exit | Reviewed decision or an explicit evidence gap. |
