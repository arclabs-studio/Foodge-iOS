---
title: WU-30-F — the plant-based pack, built in one sitting and left open on a broken preview host
tags: [foodge, session, catalogue, foodge-plus, verification]
date: 2026-12-19
ledger: WU-30-F, D197–D199
---

# WU-30-F — plant-based pack (19 Dec 2026)

**Outcome:** built, gate green, **not closed**. 0 warnings, 795/795 (from 763). Six vegan variants
appended to the catalogue behind `CataloguePack.plantBased`; `DishSelection.select` ranks over
`DishCatalogue.allEntries` (modulus 33) and filters by `ownedPacks`; `TodayFlowView` relays
`FoodgePlusViewModel.ownedPacks` into `TodayViewModel.setOwnedPacks`. No schema change, no new UI.

Plan: `docs/migrations/2026-12-19-wu-30-f-plant-based-pack.md`. Reasoning:
[[a-pack-dish-has-its-own-rotation-slot]].

## Decisions taken in the session

- D197–D199 written to the ledger (owner's choices from the planning session).
- Owner approved the six dishes and their Spanish as proposed ("Approve all six").
- The pack rule went into CLAUDE.md, because DESIGN.md has no catalogue section (my call; recorded
  as a deviation in the ledger).

## What the auditors caught

- `arc-constitution-review`: three wording claims wider than the code — "later nights only" (a new
  verdict the same evening uses the current pool), "a refund returns exactly the free picks"
  (only given the same history; recency still applies), and D167's test clause dropped with no
  amendment. All fixed in the comment, D197/D198 and the decision note.
- `arc-test-engineer` wrote the tests before the code; three lines passed a `String` where
  `#expect` wants a `Comment`. Unrunnable-as-written is worth expecting from tests authored
  against an API that does not exist yet.

## What closed unverified

- The preview simulator died mid-session: `dyld_sim: Library not loaded: /usr/lib/libSystem.B.dylib`
  from the iOS 27.0 runtime volume. One bare render of `TodayFlowView` succeeded before it; nothing
  after. Tests on the test simulator were unaffected. Renders, `arc-audit-accessibility` and the
  owner's hand walk are owed.
- The expected 27 → 33 breakage did not happen: no existing test pinned a literal production pick.

## After the Xcode restart

`arc-verify-ui`: 795/795, 0 warnings, 6 of 7 es AX 5 renders, no visual defect; one render lost to
the same `dyld_sim` crash, so the restart did not fully cure the preview runtime.
`arc-audit-accessibility` (report only): 0 BLOCKER, 0 MAJOR, 2 MINOR in untouched code, left for
the owner. It noticed that no view lists ingredients — the new ingredient name ships unseen.

## Next

Owner walk, then PR into `develop`. WU-30-D is still open until its own walk
on or after 23 Dec 2026.
