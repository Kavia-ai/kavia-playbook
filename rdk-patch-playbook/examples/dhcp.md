# Worked example: keep a configured lease duration

**Fictional desk exercise.** No real upstream implementation, customer patch, case ID or measured result is represented. No device is needed to assess the supplied facts.

## Read the three inputs

| Input | Synthetic observation |
| --- | --- |
| Old vanilla component | At LAN start the DHCP service receives a default lease duration of 3600 seconds. |
| Ordered downstream patch `DEMO-01` | Reads the persisted duration before starting DHCP. With a configured value of 7200, the first lease and renewals use 7200. |
| New vanilla component | Live setting changes update DHCP. Cold start passes 3600 and emits no change event for an already persisted value. The existing startup interface accepts a duration, and the persisted value is readable by the same component before startup. |

**Try it:** Is the new change handler enough to retire `DEMO-01`? Which route applies and what observation would distinguish the target from the candidate?

## Decision and handoff

**Can be ported.** The target still misses the first lease, but the responsible component already has the value and a compatible startup interface. Pass the configured value at startup; do not replay the entire patch or redesign the live update path. If ownership or the startup contract changed, that would need fresh evidence and possibly design review instead.

| ID | Intent and criterion | Outcome | Status / next step |
| --- | --- | --- | --- |
| DEMO-01 | With persisted 7200, the first DHCP ACK after cold start advertises 7200; live updates and ordinary renewal still work. | Can be ported | Pending reviewer approval; then port-and-validate. |

In a real ledger, cite immutable revisions and locations. After approval send the reviewed layer revision and machine to the builder. Only a returned build/image ID opens device validation.

## Expected evidence, not test results

Use the same wired client, isolated LAN and persisted configuration. Inspect the lease duration in the client's first ACK, not the remaining lifetime of an old lease. Check connectivity and renewal separately.

| Image | Expected first lease | Actual observation | Automatics status |
| --- | --- | --- | --- |
| Vanilla target | 3600 s | Not measured | Not run |
| Candidate | 7200 s | Not measured | Not run |

A case that merely checks address acquisition does not prove lease duration. Record the missing assertion as a coverage gap instead of reporting an automated pass.

## Summary

| Topic | Summary |
| --- | --- |
| Finding | Live updates do not establish correct cold-start behavior. |
| Route | The existing interface supports a bounded port after review. |
| Evidence | Expected values are not observed results. |
