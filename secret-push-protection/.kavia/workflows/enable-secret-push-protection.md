---
name: enable-secret-push-protection
description: Inventory and configure GitHub secret scanning, push protection and branch protection, then prove the block with a safe canary.
---
# Enable secret push protection

Use the prevent-secret-pushes guide. Work read-only during inventory; every
settings change needs approval. Never rotate or display a real secret.

| Stage / role | Action | Output and gate |
| --- | --- | --- |
| 1. Inventory / engineer + KAVIA | Read Secret Protection, secret scanning, push protection, AI detection, non-provider patterns, delegated bypass, and branch protection for the target repositories. | Settings inventory with gaps and owners. No changes. |
| 2. Repository settings / engineer | With approval enable secret scanning, push protection, AI detection, non-provider patterns and validity checks; fix `.env` gitignore rules and placeholder sample files through a PR. | Repository settings applied; PR opened for hygiene. |
| 3. Organization settings / org owner | Apply an organization security configuration for current and future repositories; enable delegated bypass with a security reviewer group. | Org-wide baseline and named bypass reviewers. |
| 4. Branch protection / engineer + owner | Require PR review, disallow direct pushes, include admins. Add required checks only when they exist. | Default branch protected; direct pushes blocked. |
| 5. Canary / engineer | On a scratch branch push a supported test secret from provider documentation and confirm GitHub rejects it. Delete the branch and record the block message. | Canary evidence. If the push is not blocked, stop and investigate before claiming coverage. |
| 6. Handoff / engineer | List exposed-secret alerts by type and owner without values. Assign rotation to the credential owners; resolve alerts after revocation. | Rotation handoff and follow-up owners. |

Start prompt: “Assess secret push protection for OWNER/REPO. Use the prevent-secret-pushes guide. Return the settings inventory and proposed changes only. Do not change settings or push anything.” After approval, apply the repository changes and run the canary test. Keep live secret values out of all outputs.

## Summary

| Topic | Summary |
| --- | --- |
| Question | Which repositories can block a secret before it lands, and what is still missing? |
| Accounting | One row per repository setting, with an owner for each gap. |
| Gate | No settings changes without approval; no completion claim without a blocked canary. |
