# kavia-playbook

Reusable KAVIA playbooks, skills, and workflows for engineering teams.

## Start here

**[RDK-B patch migration playbook](rdk-patch-playbook/README.md)** — assess a downstream Yocto patch series against a new release, port only what is needed, and collect device and Automatics evidence. New to the project? Try the [worked example](rdk-patch-playbook/examples/dhcp.md) before connecting any hardware.

**Using KAVIA in VS Code?** [Set up the five RDK skills in your project](rdk-patch-playbook/README.md#how-to-use-this-playbook) with one chat prompt, or try one guide without saving it.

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
| Organization | One folder per use case, with its own `.kavia/workflows/`. |
| Public content | Instructions, prompts, empty templates and fictional examples only. |
