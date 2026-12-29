# Post-quantum TLS migration skills

Use the [setup checks](../getting-started.md) once per environment or account.
The readiness workflow uses the inventory and verification skills; the rollout
skill is only for an approved canary. No skill changes production by itself.

| Skill | Use it when | Output |
| --- | --- | --- |
| [TLS endpoint inventory](tls-endpoint-inventory/SKILL.md) | A codebase or AWS account needs a PQ migration assessment | Endpoint-and-hop inventory with data sensitivity and current key-exchange status |
| [Hybrid PQ TLS rollout](hybrid-pq-tls-rollout/SKILL.md) | An inventory row is approved for a listener-policy change | IaC diff/PR applying the hybrid policy to one listener, with rollback |
| [Verify PQ negotiation](verify-pq-negotiation/SKILL.md) | A listener changed, or a baseline is needed | Probe results, client matrix, and `tls_keyexchange` distribution with a pass/fail verdict |

## Summary

| Topic | Summary |
| --- | --- |
| Setup | Three portable skills are available for project installation. |
| Routing | Inventory and baseline first; rollout only for approved canaries; verification gates every change. |
| Storage | Keep account-specific inventories, credentials, and connection-log evidence in the private project. |
