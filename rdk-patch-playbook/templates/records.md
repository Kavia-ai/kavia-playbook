# Private migration records

Copy these tables into your **private** tracker. Replace placeholders with stable IDs, full commit SHAs and links to approved private evidence. References are preferable to raw logs. For a different project, change components and tests without changing how decisions are traced.

## Baseline manifest (once per revision set)

| Manifest ID | Layer + SHA | Component | Original upstream SHA | Downstream patch set/ref | Target SHA | Machine / board | Baseline image | Build owner |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `<M>` | | | | | | | | |

## Patch ledger (one row per patch; group related IDs)

| ID | Manifest | Layer path / recipe / order | Selection / dependencies | Behavior | Original and target evidence | Decision / reason | Acceptance criterion | Reviewer / status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `<P>` | | | | | | | | |

## Validation (one row per image and case)

| Patch/group | Build / image | Board / client | Trigger and expected assertion | Observed result | Case / run ID or manual | Status | Private evidence / gap owner |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `<P>` | | | | | | | |

## Quality and cost (one row per reviewed batch)

| Batch | Assessed / accepted | Corrected decisions / false retirements | Model tokens if available | Tokens per accepted decision | Engineer review time |
| --- | --- | --- | --- | --- | --- |
| `<batch>` | | | | | |

Calculate tokens per accepted decision only when usage is available and the denominator is nonzero. Compare similar patch groups. A cheap batch that retires needed behavior is not a success.

## Summary

| Topic | Summary |
| --- | --- |
| Pin | Reuse one manifest per revision set. |
| Trace | Join ledger and validation by patch/group ID. |
| Measure | Track review corrections alongside cost. |
