# Migrate an RDK-B patch series with KAVIA

Use this when moving downstream broadband gateway changes onto a newer upstream release. The running example is a PNM/Utopia LAN migration to a 26Q2 target with Banana Pi validation. Substitute your own release, recipes and board. Success means every supplied patch has a defensible decision, not that every patch has been reapplied.

## Try it without installing the playbook

Start with the [fictional DHCP exercise](examples/dhcp.md). No private checkout, hardware, or saved skills are needed. Attach the [upstream triage guide](skills/upstream-triage.md) to a KAVIA session and paste only the **Read the three inputs** table from the exercise. Then ask:

> Use this guide for this task only. Should I retire or adapt this patch? What lease duration would a LAN client see on its first connection after a cold start, and why? Do not save a skill, change code, or run tests.

**Check your answer:** the target handles live changes but starts with the 3600-second default instead of the persisted 7200 seconds. **Adapt** the missing startup behavior rather than retiring the patch. These numbers are expected outcomes in a fictional example, not measured results.

## How to use this playbook

Install the [KAVIA extension for VS Code](https://marketplace.visualstudio.com/items?itemName=kavia-ai.kavia-chat) if needed. Open **the project where you want the playbook installed**, sign in to KAVIA, open the **Task** tab, and submit:

```text
Set up the entire RDK patch playbook in my current project from:
https://github.com/Kavia-ai/kavia-playbook/tree/main/rdk-patch-playbook

Read this folder’s README, skills/README.md, the five skill guides it lists, and every file in .kavia/workflows/. Create one reusable project skill per guide, preserving its instructions. Install both workflows, assess-patch-batch.md and port-and-validate.md, in .kavia/workflows/ at my open project root. Preserve filenames, YAML headers, and workflow contents.
Perform the setup rather than giving me manual steps. Skip identical items; ask before replacing anything different. Leave unrelated files alone. Do not run either workflow, port patches, build images, access devices, or edit application code.
When finished, list the skills you created and the workflows you installed. List items that were already present or unresolved separately. Account for all five guides and both workflows. If a source is inaccessible or an installed item is not discoverable, say which one.
```

If prompted for a save scope, choose **Project**. KAVIA lists the skills it created when setup finishes. To verify availability, ask KAVIA in the **Task** tab:

- “List the workflows available in this project. Do not run them.” Look for `assess-patch-batch` and `port-and-validate`.
- “List the skills available in this project.” Compare the names with the five guides in the [skills index](skills/README.md).

If an expected item is missing, give KAVIA its name in the Task tab and ask why it is not available. If the Task cannot read GitHub, download the use-case folder and provide its README, skills index, five guides, and [two workflow files](.kavia/workflows/) as inputs instead.

## Your first project run

1. **Prepare a private engineering workspace:** follow [Getting Started](getting-started.md). Establish which host edits code, which builds images and which runs tests.
2. **Make a private working copy of the [records](templates/records.md).** Pin the layer and source revisions once. Use stable patch IDs across assessment, code review and tests.
3. **Assess before editing:** use [the skills index](skills/README.md) and [assessment workflow](.kavia/workflows/assess-patch-batch.md). Try one dependency group first. A reviewer signs off on the decision.
4. **Port only approved behavior:** follow [port and validate](.kavia/workflows/port-and-validate.md). Record what the board proved and what still requires product hardware.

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
| Try | Use the fictional DHCP inputs to practice a decision without installing anything. |
| Setup | Use the Task tab to create five skills and install two workflows; verify before running them. |
| Assess | Review the inventory and intent before making changes. |
| Finish | Record the reviewed decision and, for ports, build and test evidence. |
