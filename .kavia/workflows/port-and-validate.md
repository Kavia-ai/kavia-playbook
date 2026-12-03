---
name: port-and-validate
description: Port one approved behavior group and gather build, reference-board and Automatics evidence for review.
---
# Port and validate one behavior group

Use a private branch and private evidence store. Bring approved ledger rows, pinned target, acceptance criteria and the PNM/Utopia port, Banana Pi validation and Automatics evidence guides. Separate engineering, builder and lab permissions.

## Stages

| Stage / role | Inputs and action | Output and gate |
| --- | --- | --- |
| 1. Implement / engineer + KAVIA | Confirm approved group and target SHA; make the smallest behavior-preserving change and check layer order. | Private diff linked to IDs. Stop for review on scope or interface change. |
| 2. Build / authorized builder | Build the reviewed layer and recipe for the recorded machine. | Build result, image ID and revisions. No image or failed build: stop before deployment. |
| 3. Validate / lab owner | Confirm device model, recovery and independent management. Run baseline smoke then compare the behavior on identified baseline and candidate. | Paired observations, including LAN-client evidence; stop if setup invalid or recovery unavailable. |
| 4. Capture / QA | Map a verified Automatics assertion, run or hand off to an authorized operator. | Private case/run IDs and result, or documented gap; do not equate manual and automated results. |
| 5. Decide / reviewer | Check evidence against approved criterion and product hardware limitations. | Accept, rework or defer with owner and residual risk. Failed attempts remain in the record. |

Start prompt: “Process approved group `<IDs>` from manifest `<M>`. Stop at any unmet gate. Link artifacts instead of including raw logs. Return actual results separately from expected outcomes.” After failure resume at the first invalidated stage; a changed build needs new image-specific evidence.

## Summary

| Topic | Summary |
| --- | --- |
| Input | Approved port or adaptation. |
| Evidence | Build and image IDs, paired observations, case/run outcome. |
| Exit | Reviewed result or explicit blocker; no assumed hardware coverage. |
