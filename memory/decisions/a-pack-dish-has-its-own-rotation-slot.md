---
title: A pack dish has its own rotation slot; base slots never move
tags: [foodge, decision, catalogue, foodge-plus, rotation]
date: 2026-12-19
ledger: D197, D198, D199
---

# A pack dish has its own rotation slot; base slots never move

## What happened

WU-30-F ships the first Foodge+ catalogue pack (plant-based, six vegan variants, one per Treat and
Balanced family). D170 already said "rotation is modulo the full catalogue including every pack,
owned or not" and "a purchase or a refund never moves the pick". Read literally, the second
sentence makes the pack invisible: if the pick can never move, buying the pack changes nothing.

## Decision (owner, 19 Dec 2026)

- **D197** — `CatalogueEntry` gains `pack: CataloguePack?`. `DishCatalogue.entries` stays the 27
  base entries; `allEntries` is `entries + packEntries`. Pack entries are **appended**, never
  interleaved, so every base entry keeps its catalogue index. `entry(id:)` searches `allEntries`,
  so a past pack dish keeps its name after a refund (D168).
- **D198** — `DishSelection.select` is always handed `allEntries`. Index and modulus come from that
  array. Ownership is one more candidate filter (`pack == nil || owned`). So base dishes rank in
  the same relative order for everyone; an owner's pick differs only on nights a pack dish's slot
  ranks first; a refund returns exactly the free picks — **given the same history**. Recency
  still applies, so a pack dish in the last three days counts against its family for a former
  owner until it leaves the window. A saved verdict is never re-picked; a new verdict (even the
  same evening) uses the pool as it stands.
- **D199** — `ownedPacks` defaults to `[]` in `DishSelection` and `TodayViewModel`.

## Why

The alternative readings each break something D40/D170 protect: a base-count modulus makes a pack
dish tie with a base dish's slot; an entitled-pool modulus moves every pick on purchase and refund.
Appending rather than interleaving keeps the release-time shift to the modulus change alone
(27 → 33).

## Consequences

- Shipping the pack moves production picks once for everyone. Tests that pin a specific production
  pick (`TodayViewModelTests`, `DemonstrationScenarioOutcomeTests`) may change — that is a rule
  change needing the owner's approval per expectation, not a test to bend.
- "Base + pack still serves every diet" is not a separate test: adding candidates cannot empty a
  category, so it could not fail once the base test passes. D197 records this as an amendment to
  D167's test clause.
- Passing `DishCatalogue.entries` (base) to `select` in production would silently restore modulus
  27. The call site in `TodayViewModel.finish` must pass `allEntries`.

## See also

- [[the-catalogue-is-a-domain-constant-not-a-seam]]
