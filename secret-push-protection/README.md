# Block secrets before they land with KAVIA

Use this use case to configure GitHub's built-in leak prevention: Secret
Protection, push protection, delegated bypass, and branch protection. It covers
organization and repository settings, proof that the block works, and the
handoff when a secret has already been exposed. It uses GitHub features only —
no additional scanners or services are required.

Secret scanning finds credentials in existing history; push protection blocks
new pushes that contain supported secrets. GitHub will not block every
secret-looking string: detection depends on the supported pattern, token
version, and push size, and a secret that already has an alert may not be
blocked again. Treat the controls as layers, not a guarantee.

## Try it without installing the playbook

Attach the [prevention guide](skills/prevent-secret-pushes.md) to a KAVIA
session and ask: “Which GitHub settings block a push that contains a key? How
would I prove the block without using a real key? Do not change settings, run
pushes, or rotate anything.” Check: it names Secret Protection, push
protection, delegated bypass, and branch protection, and it separates
prevention from rotation.

## Install in your private project

Open the consuming project in VS Code, sign in to the
[KAVIA extension](https://marketplace.visualstudio.com/items?itemName=kavia-ai.kavia-chat),
and paste this in the **Task** tab:

```text
Set up the secret push protection playbook in my current project from:
https://github.com/Kavia-ai/kavia-playbook/tree/main/secret-push-protection
Read the use-case README and skills/README.md. Create one reusable project skill per guide linked by the skill table, preserving its instructions. Install every Markdown workflow from the use case's .kavia/workflows/ into .kavia/workflows/ at my project root, preserving filenames, YAML headers and contents.
Skip identical items, ask before replacing different ones, and leave unrelated files alone. Perform setup only. Do not run any skill or workflow, change repository or organization settings, or rotate credentials. Report newly created, already present/skipped, and unresolved items by name. Reconcile the report with both source inventories; identify unreadable sources or items not discoverable after setup.
```

Choose **Project** if asked for scope. Verify separately in the Task tab:

- “List the skills available in this project without running them.” Compare
  with the guide in the [skill index](skills/README.md).
- “List the workflows available in this project without running them.” Look
  for `enable-secret-push-protection`.

## Your first project run

1. In the Task tab ask: “Use `enable-secret-push-protection` for
   `OWNER/REPO`. Inventory the current settings and tell me what is missing.
   Do not change anything yet.”
2. Review the inventory. With repository admin approval, apply the missing
   repository settings. Organization-wide enforcement and bypass reviewers
   need an organization owner.
3. Prove the block with the canary test in the
   [prevention guide](skills/prevent-secret-pushes.md). Delete the test branch
   afterward. Record the result and the approver.
4. If the review finds live secrets, hand them to the credential owners for
   rotation. Do not paste values into tickets, chat, or the playbook.

## Summary

| Topic | Summary |
| --- | --- |
| Setup | One skill and one workflow; installation does not execute them. |
| Assessment | Inventory secret scanning, push protection, bypass settings, and branch protection per repository. |
| Delivery | Apply repository settings with approval; organization-wide controls need an owner. |
| Evidence | A blocked canary push, the applied settings, and a named owner for remaining gaps. |
