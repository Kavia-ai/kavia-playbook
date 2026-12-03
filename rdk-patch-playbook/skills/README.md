# RDK patch migration skills

This directory is for reusable RDK-B patch migration skills, one Markdown file per skill. Setup and prerequisite checks belong in the playbook’s Getting Started instructions, not in a skill.

## Planned skill files

- `patch-inventory.md` — identify patches and record their application order and dependencies.
- `upstream-triage.md` — compare each patch’s intended behavior with the target release.
- `pnm-utopia-port.md` — port approved PNM and Utopia changes.
- `banana-pi-validation.md` — compare baseline and candidate behavior on the reference device.
- `automatics-evidence.md` — link tested behavior to Automatics cases and results.

Keep customer patches, credentials, device details, and run evidence in the private project workspace.
