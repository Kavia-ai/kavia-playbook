# Getting started: from VS Code to a private patch workspace

You need an authorized source checkout, an approved KAVIA tenant and model route, and the release references supplied by the project owner. Hardware is not required for initial inventory. Device validation also needs a known-good baseline image, a lab owner, a recovery method, a LAN client and access to the team's Automatics runner. Do not place credentials in prompts or public issues.

## Choose the SSH route

```mermaid
flowchart LR
  V[Engineer: VS Code and Remote SSH] -->|Direct if supported| P[Banana Pi: device under test]
  V -->|Fallback workspace| H[Approved Linux development host]
  H -->|SSH for observation| P
  W[Private source workspace] --> B[Approved Yocto build system]
  B -->|Identified image via lab procedure| P
  T[Automatics runner] -->|Lab integration| P
  L[Ethernet LAN client] --- P
```

1. In VS Code, select **Remote-SSH: Connect to Host**, choose the lab-approved SSH alias and verify its host fingerprint against the lab record. Open the authorized project folder. Do not turn off host-key checking.
2. In the remote window, open the KAVIA extension, sign in to the approved environment and start a project session for that folder. Check the remote terminal with `hostname`, `git rev-parse --show-toplevel` and `git rev-parse HEAD`. Expected: the intended host, private checkout and approved commit. A plain SSH shell alone does not prove extension compatibility.
3. If the board image cannot run VS Code Server or the extension cannot read the checkout, use the development host as the Remote-SSH workspace instead. Keep the Pi as device under test. Do not install development dependencies onto the reference image to make it pass. Builds stay on the approved builder for either route.
4. Fill in the [private baseline manifest](templates/records.md). A release name is not a commit. Record each component separately; the layer commit is not the Utopia or PNM commit. Mark unknown inputs explicitly.

**Verification prompt:** “Without modifying files, report the host, workspace and checked-out revisions you can verify. Compare them with my baseline manifest. List inaccessible references and capabilities separately. Do not print credentials or full environment dumps.”

## Load the guides and workflows

The Markdown skill guides are portable instructions, not automatically installed extension commands. For a first run, open or attach the relevant guide to the KAVIA session and paste its prompt with your private record IDs. If the team registers the guide using its supported KAVIA skills mechanism, confirm it appears in the project's skill selector before relying on it.

This use case owns its [workflow directory](.kavia/workflows/). To explore it directly, open `rdk-patch-playbook/` as the workspace root, not the whole catalog. To reuse the two workflows in a private project, copy the `.md` files from that directory into `.kavia/workflows/` at the root of the **private consuming workspace**. Keep filenames and YAML headers unchanged. Make the referenced skill guides available to that workspace. Confirm both names are visible in the workflow catalog; otherwise follow the stages manually. Before giving an agent private code, verify its data route is authorized. GitHub MCP access to the public playbook does not grant access to private repos.

## Before a device run

Ask the lab owner to identify the board model, baseline image, allowed deployment procedure, management path independent of the LAN being tested, and known-good recovery image or console. Verify which real Automatics cases support that board and Ethernet client. No runner access? Continue assessment, record **not run**, and hand execution to the operator. Do not change LAN settings over your only recovery connection.

## References

[VS Code Remote SSH](https://code.visualstudio.com/docs/remote/ssh/) · [Remote Linux requirements](https://code.visualstudio.com/docs/remote/linux) · [KAVIA extension](https://marketplace.visualstudio.com/items?itemName=kavia-ai.kavia-chat) · [Yocto devtool](https://docs.yoctoproject.org/dev-manual/devtool.html) · [Automatics RDK-B validation setup](https://wiki.rdkcentral.com/spaces/RDK/pages/175119738/Automatics+RDKB+Tests+Validation+Setup)

## Summary

| Topic | Summary |
| --- | --- |
| Source | Verify private repo access and immutable revisions. |
| SSH | Use direct board development only when compatible; otherwise use a development host. |
| Recovery | Verify management, recovery and runner access before a device change. |
