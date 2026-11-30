---
title: Recency reads each day's latest pick, and a failed read degrades to rotation
tags: [foodge, decision, catalogue, selection, persistence]
date: 2026-11-30
ledger: D164
---

# Recency reads the latest pick, and degrades on failure

## Decision

WU-30-0 wires D139's "avoid the last three days" (D160). Three forks, all settled with the
owner on 30 Nov 2026:

1. **Shape.** `CaseStore.recentSelections()` is a protocol **extension** built on `allCases()`,
   not a new requirement. Seven conformers (four are test fixtures) stay untouched. Demonstration
   mode gets it for free because it runs the same `PersistenceActor` in memory.
2. **What counts.** One dish per saved day: the **latest revision's recommendation**, dated by
   its `evidence.evaluatedAt`. Not earlier re-runs of that day, not the runner-up.
3. **Failure.** If history cannot be read, the verdict still arrives — selection runs with no
   recency, and `TODAY recency=unreadable` is logged.
   A cancelled read is different: it returns to gathering and records nothing (found by
   `arc-constitution-review` — the first version swallowed `CancellationError` into this path).

The 1…3-local-day window stays in `DishSelection`, which already computes it with
`startOfDay` on the injected calendar (DST-safe). Today's own case is day 0, so a re-run
today is never steered by today's earlier pick.

## Alternatives and their cost

- New requirement: a predicate fetch of only recent days, paid for with seven implementations.
  The history is one person's — the fetch saving is irrelevant.
- Counting every revision or the alternative: avoids dishes the person may never have eaten.
- Failing the verdict: blocks dinner over a tie-break.

## See also

- [[recency-was-never-wired]]
- [[rotation-is-a-continuous-day-index]]
