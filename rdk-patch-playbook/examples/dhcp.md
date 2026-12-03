# Worked example: keep a configured lease duration

**Fictional desk exercise.** No upstream implementation, customer patch, case ID or measured result is represented here. You can complete the assessment below without a device.

## Read the three inputs

| Input | Synthetic observation |
| --- | --- |
| Original component | On LAN start the service uses a default lease duration of 3600 seconds. |
| Downstream patch `DEMO-01` | Reads the configured duration before starting the DHCP service. A configured value of 7200 is used for the first lease as well as renewals. |
| Target component | Has a new setting-change handler that updates the duration. Cold start still starts the service with 3600; no change event is emitted for an already persisted setting. |

**Try it:** would you retire the patch because the target has a duration handler? What would a client have to observe to prove equivalence?

## Decision and handoff

**Adapt**, not retire. The target implements live updates but misses startup ordering. Ledger row: `DEMO-01 → example LAN recipe, order 1 → persisted configuration must affect the first lease → adapt, pending reviewer approval`. A real row must also cite immutable source revisions and code locations. A reviewer should request a startup assertion and verify that ordinary renewal still works.

After approval, the proposed change is to feed persisted configuration through the target's configuration path before DHCP starts, not replay the old patch verbatim. Send the reviewed layer revision and machine to the builder. Only a returned build/image ID opens device validation.

## Expected evidence, not test results

With the same wired client, isolated LAN and persisted value of 7200, compare the first DHCP ACK after cold start. Inspect the lease time supplied to the client, not the remaining lifetime of an old lease. Check ordinary connectivity and renewal separately.

| Image | Expected first lease in this scenario | Actual observation | Automatics status |
| --- | --- | --- | --- |
| Vanilla target | 3600 s | Not measured | Not run |
| Candidate | 7200 s | Not measured | Not run |

If the catalog only checks that a client receives an address, record a coverage gap for lease duration. Hand the lab owner the missing assertion; don't report an Automatics pass. Transfer this exercise to another behavior by replacing the trigger, observable difference and equivalent target implementation.

## Summary

| Topic | Summary |
| --- | --- |
| Finding | Live updates do not establish correct cold-start behavior. |
| Action | Adapt only the missing behavior after approval. |
| Evidence | An expected number is not an observed test result. |
