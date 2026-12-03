# Collect RDK Automatics evidence

**Use when:** a reviewed acceptance criterion and a testable image are available. Bring the private case catalog, device eligibility, runner/operator access and lab preconditions. Do not fabricate case IDs or trigger tests outside an approved device group.

1. Find a real case whose assertions match the requirement. A generic DHCP lease-acquisition case does not prove a custom lease duration. Record case ID/version, device group, topology and gap if the assertions are incomplete.
2. Request or run the same eligible case on baseline and candidate, through the authorized lab procedure. Keep separate run IDs and image IDs. If KAVIA cannot access the runner, hand this information to the lab operator; no connector or API is assumed.
3. Capture observed assertion, run result and private artifact reference. Distinguish **passed**, **failed**, **blocked**, **unsupported**, and **not run**. Preserve failed runs alongside reruns. Assign coverage gaps to an owner; do not convert a manual observation into an Automatics pass.

**Prompt:** “For `<acceptance criterion>`, map only verified case IDs. Return the assertion each case covers, baseline/candidate run IDs and results. If no matching case or runner is available, return a gap and operator handoff.”

## Summary

| Topic | Summary |
| --- | --- |
| Mapping | Match the assertion, not just the case title. |
| Evidence | Link image, device, case, run and result. |
| Gap | Missing coverage is explicit; never invent a pass. |
