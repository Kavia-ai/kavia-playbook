# Secret push protection skill

Use the [setup checks](../README.md#your-first-project-run) once per repository
or organization. The workflow inventories settings first; changes require
explicit approval.

| Skill | Use it when | Output |
| --- | --- | --- |
| [Prevent secret pushes](prevent-secret-pushes.md) | A repository or organization needs GitHub-native leak prevention | Settings inventory, approved configuration, canary-test evidence, and a bypass/rotation handoff |

## Summary

| Topic | Summary |
| --- | --- |
| Setup | One portable guide is available for project installation. |
| Routing | Inventory first, apply with approval, prove the block, then document gaps. |
| Storage | Keep account-specific settings and alert lists private; never store secret values in the project or playbook. |
