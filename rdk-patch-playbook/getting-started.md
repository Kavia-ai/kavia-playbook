# Getting started: prepare a private RDK-B patch workspace

Open an authorized project using an approved tenant and model route. Initial assessment needs source, not hardware. Never paste credentials, full environment dumps or private patches into public issues.

## Three-input preflight

Fill in the [baseline manifest](templates/records.md) before assessment. A release label is not a revision. An RDK workspace may use a manifest to assemble many repositories; do not treat the workspace, layer and component as one Git history.

| Input | What to pin and check |
| --- | --- |
| Old vanilla release | Record the manifest repository and immutable revision (or equivalent checkout provenance). Resolve the affected recipe to its component repository, path and exact source commit. Confirm this is the unpatched baseline. |
| Downstream layer | Record the layer repository and commit, machine, recipe and active append. Determine the effective ordered patch list including machine overrides. Resolve each supplied ID to its patch and any prerequisite patches. |
| New vanilla target | Independently resolve the target manifest revision, recipe and component checkout. Verify the unpatched target commit, including moved or replaced components. Do not assume old and new paths match. |

Repeat component entries as needed and record how each revision was resolved. If an input is inaccessible or selection is uncertain, record which IDs it affects and who can supply the evidence. Inventory may continue; do not decide those rows.

## Choose the workspace and lab route

**Illustrative topology only.** Confirm the actual hosts, image delivery procedure and evidence retrieval path with the lab owner. Roles may share hosts or be separate; no jump host or runner placement is assumed.

```mermaid
flowchart LR
  V[VS Code with private workspace] --> B[Authorized Yocto builder]
  B -->|Approved image delivery| P[Reference board]
  T[Automatics runner or operator] -->|Lab procedure| P
  T --> R[Private run record]
  L[Ethernet LAN client] --- P
```

1. For a remote checkout, use **Remote-SSH: Connect to Host**, choose the approved alias and verify its fingerprint. Open the project in the remote window. Prefer an approved development host if the board cannot run VS Code Server. Do not install development dependencies on a reference image to make it work.
2. Confirm KAVIA can read the intended workspace. Check `hostname` and, inside each relevant checkout, `git rev-parse --show-toplevel` and `git rev-parse HEAD`. Match the results to the manifest. An SSH shell alone does not prove extension compatibility.
3. Ask in the Task tab: “Without editing files, compare the accessible checkouts with my three pinned inputs. List verified revisions, unresolved selections and affected IDs. Do not print secrets.” Install and verify the six skills and three workflows using the [setup prompt](README.md). To try a guide without installing, attach its Markdown for one task only.

## Before a device run

Have the lab owner confirm board model, baseline image, builder, approved deployment procedure, access independent of the LAN under test, recovery image or console, Ethernet client, runner operator and how to retrieve the case/run result. Without runner access, record **not run** and request an operator handoff. Without recovery, do not deploy or change LAN settings.

## References

[VS Code Remote SSH](https://code.visualstudio.com/docs/remote/ssh/) · [Remote Linux requirements](https://code.visualstudio.com/docs/remote/linux) · [KAVIA extension](https://marketplace.visualstudio.com/items?itemName=kavia-ai.kavia-chat) · [Yocto devtool](https://docs.yoctoproject.org/dev-manual/devtool.html) · [Automatics RDK-B validation setup](https://wiki.rdkcentral.com/spaces/RDK/pages/175119738/Automatics+RDKB+Tests+Validation+Setup)

## Summary

| Topic | Summary |
| --- | --- |
| Inputs | Pin both vanilla sources and the ordered downstream layer. |
| Workspace | Verify the actual component checkouts; keep blocked rows pending. |
| Lab | Confirm the team's real build, deployment, recovery and test routes before use. |
