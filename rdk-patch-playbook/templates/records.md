# Private migration records

Copy the blank tables into a private project Markdown ledger. Never publish populated records in the playbook. Use immutable revisions and links to approved private evidence rather than raw patches or logs.

## Baseline manifest (once per revision set)

| Manifest ID | Component / recipe | Old vanilla manifest ref; repo/path @ SHA | Downstream layer @ SHA; patch set / effective order ref | New vanilla manifest ref; repo/path @ SHA | Machine / board | Baseline image | Build owner |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `<M>` | | | | | | | |

Use one row per affected component. Without a release manifest, record equivalent pinned checkout provenance. Do not substitute a layer SHA for a component SHA.

## Patch ledger (one row per original ID)

| ID / manifest | Layer path / recipe / order | Selection / prerequisite IDs | Intended behavior | Old, downstream and target evidence | Fitment outcome / reason | Acceptance criterion | Group ID / target patch ref | Reviewer / status / gap owner |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `<P> / <M>` | | | | | | | | |

Outcomes: **no longer required**, **can be ported**, **needs redesign**. Keep outcome blank when evidence is insufficient; use status `pending evidence`, name the missing fact and assign an owner. Record who approved the recommendation. An approved redesign recommendation opens design review, not implementation. Reconcile distinct supplied IDs with ledger rows after every batch.

## Consolidation and design review

| Group ID / original IDs | Shared feature or ticket / proposed change | Dependencies / order | Criterion per ID | Group decision / reviewer | Design ref / approval if required | Final target patch ref |
| --- | --- | --- | --- | --- | --- | --- |
| `<G> / <IDs>` | | | | | | |

Log rejected as well as approved groups. A shared ticket does not justify combining different behaviors. After implementation put the same final target patch reference on **each** approved member row. For a single-ID redesign, record that ID and design approval without inventing a consolidation group.

## Find and share the working ledger

In the consuming project's **private CodeWiki**, use its Artifacts index to link the ledger under a recognizable title, e.g. `Patch fitment — <manifest ID>`. If the ledger is held in a private tracker, link its access-controlled record rather than copying it. Give authorized reviewers the private link and manifest/batch IDs; confirm they can open it without broadening access. If no private CodeWiki is configured, use the approved tracker and record its location in the team's handoff.

## Validation (one row per image and case)

| Patch/group | Build / image | Board / client | Trigger and expected assertion | Observed result | Case / run ID or manual | Status | Private evidence / gap owner |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `<P>` | | | | | | | |

## Quality and cost (one row per reviewed batch)

| Batch | Assessed / accepted | Corrected decisions / false retirements | Model tokens if available | Tokens per accepted decision | Engineer review time |
| --- | --- | --- | --- | --- | --- |
| `<batch>` | | | | | |

Calculate tokens per accepted decision only when usage is available and the denominator is nonzero. Compare similar groups and track review corrections alongside cost.

## Summary

| Topic | Summary |
| --- | --- |
| Pin | Identify both vanilla sources and the exact ordered layer. |
| Trace | Keep each source ID, criterion, approval and target reference. |
| Share | Link the working ledger privately; don't publish engineering evidence. |
