# Migrate an RDK-B patch series with KAVIA

Use this when moving downstream broadband gateway changes onto a newer upstream release. The running example is a PNM/Utopia LAN migration to a 26Q2 target with Banana Pi validation. Substitute your own release, recipes and board. Success means every supplied patch has a defensible decision, not that every patch has been reapplied.

## Your first run

1. **Learn without hardware:** walk through the [synthetic DHCP lease example](examples/dhcp.md). Try answering the review question before reading its answer.
2. **Prepare a private engineering workspace:** follow [Getting Started](getting-started.md). Establish which host edits code, which builds images and which runs tests.
3. **Make a private working copy of the [records](templates/records.md).** Pin the layer and source revisions once. Use stable patch IDs across assessment, code review and tests.
4. **Assess before editing:** use [the skills index](skills/README.md) and [assessment workflow](../.kavia/workflows/assess-patch-batch.md). Try one dependency group first. A reviewer signs off on the decision.
5. **Port only approved behavior:** follow [port and validate](../.kavia/workflows/port-and-validate.md). Record what the board proved and what still requires product hardware.

```mermaid
flowchart TD
  A[Inventory active recipe and patch order] --> B[Compare original downstream and target behavior]
  B --> C{Reviewer decision}
  C -->|Equivalent or obsolete| D[Record evidence and retire]
  C -->|Insufficient evidence or hardware| E[Record gap and owner]
  C -->|Port or adapt| F[Change and build]
  F --> G[Compare baseline and candidate on device]
  G --> H[Attach Automatics result or coverage gap]
  H --> I[Review outcome and residual risk]
```

## Use on another project

Change the pinned revisions, machine, components, test cases and acceptance criteria, not the sequence. Use local Git for repeatable comparisons; GitHub MCP or `gh` is optional for approved remote evidence. KDiff is not required. Never publish a populated ledger, customer patch, build log or device record here.

## Summary

| Topic | Summary |
| --- | --- |
| Start | Try one fictional decision before connecting to a real workspace. |
| Assess | Review the inventory and intent before making changes. |
| Finish | Record the reviewed decision and, for ports, build and test evidence. |
