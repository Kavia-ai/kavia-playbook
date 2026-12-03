# kavia-playbook

Reusable KAVIA playbooks, skills, and workflows for engineering teams.

## Start here

**[RDK-B patch migration playbook](rdk-patch-playbook/README.md)** — assess a downstream Yocto patch series against a new release, port only what is needed, and collect device and Automatics evidence. New to the project? Try the [worked example](rdk-patch-playbook/examples/dhcp.md) before connecting any hardware.

## How to use this playbook

1. Open **the project where you want to use the skills** in VS Code—not the public playbook repository.
2. Open **KAVIA Chat**, select **Act**, and paste this prompt:

   ```text
   Create the reusable KAVIA skills for this use case: https://github.com/Kavia-ai/kavia-playbook/tree/main/rdk-patch-playbook

   Read its `skills/README.md` and create one project skill for each of the five guides it lists. Keep the skills separate and preserve each guide’s instructions. Skip identical skills; ask before replacing one that differs. Set up the skills only—don’t run the workflows or change my project code. At the end, list the skill names and tell me how to check that they’re available.
   ```

3. When KAVIA offers a save scope, choose **Project** if the skills are intended for that project. Check that all five appear in the skill selector before relying on them. Compare the names with the [RDK skills index](rdk-patch-playbook/skills/README.md).

**If your session can’t read GitHub:** download the use-case folder, attach the five guides and their `skills/README.md` index to chat, and use the same prompt with the attachments as the source.

**To try just one skill:** attach that guide and say, “Use this guide for this conversation.” No persistent setup is needed.

## Repository layout: one folder per use case

Each top-level playbook folder is a self-contained use case. Start at its `README.md`. Keep its workflows under **`<use-case>/.kavia/workflows/`**, never in a shared `.kavia/workflows/` at the root of this catalog. For example, the [RDK migration workflows](rdk-patch-playbook/.kavia/workflows/) belong to the RDK playbook only.

```text
<use-case>/
  README.md                 Entry point for this use case
  .kavia/workflows/         This use case's KAVIA workflow files
  skills/                   Reusable instructions, one Markdown file per skill
  getting-started.md        Setup and verification, if needed
  examples/                 Worked examples, if needed
  templates/                Blank records, if needed
```

**Adding a use case:** create a sibling folder, link it from Start here, and use links relative to files inside that folder. To run its workflows, open the use-case folder as the workspace root, or copy just that use case's workflow files into `.kavia/workflows/` at the root of the consuming project. Opening the catalog root is not the same as opening a use-case workspace.

## Summary

| Topic | Summary |
| --- | --- |
| Audience | Engineers using KAVIA for repeatable engineering tasks. |
| Setup | Create project skills with the chat prompt, or attach one guide for a single conversation. |
| Organization | One folder per use case, with its own `.kavia/workflows/`. |
| Public content | Instructions, prompts, empty templates and fictional examples only. |
