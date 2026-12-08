---
name: port-and-validate
description: Implement one approved behavior group and gather build, reference-board and Automatics evidence for review.
---
# Port and validate one behavior group

Use a private branch and evidence store. Bring pinned source, approved ledger rows, criteria per original ID and the PNM/Utopia port, Banana Pi validation and Automatics evidence guides. Separate engineering, builder and lab permissions.

| Stage / role | Inputs and action | Output and gate |
| --- | --- | --- |
| 1. Confirm scope / engineer | Accept a reviewed **can be ported** row, or **needs redesign** with explicit component-owner approval of the design revision. Check target SHA and approved membership before combining changes. | Authorized scope and criterion per original ID. Without design approval, return to `redesign-patch`; without fitment evidence, return to assessment. |
| 2. Implement / engineer + KAVIA | Make the smallest approved change; check effective layer order and dependencies. | Private target patch or diff linked back to every original ID, including all consolidated members. Stop if an interface or scope change invalidates approval. |
| 3. Build / authorized builder | Build the reviewed layer and recipe for the recorded machine. | Record build result, image ID and revisions. No image or failed build: stop before deployment. |
| 4. Validate / lab owner | Verify device, recovery and independent management. Run baseline smoke, then compare identified vanilla and candidate images under the same conditions. | Paired LAN-client observations for each criterion. Stop if setup or recovery is invalid. |
| 5. Capture / QA | Map verified Automatics assertions and run or hand off to the authorized operator. | Private case/run IDs and actual results, or explicit gaps; do not equate manual checks and automated passes. |
| 6. Decide / reviewer | Check each original criterion and product-hardware limitations. | Accept, rework or defer with owner and residual risk. Preserve failed attempts. |

Start prompt: “Process approved IDs `<IDs>` for manifest `<M>`. Verify direct-port or design approval before edits. Link evidence and report actual vs expected results.” Resume at the first invalidated stage. A new image needs new image-specific evidence.

## Summary

| Topic | Summary |
| --- | --- |
| Entry | Approved direct port or explicitly approved target design. |
| Trace | Link the target change to every source ID. |
| Exit | Record build, device and case outcomes or an explicit blocker. |
