---
title: The monetization open questions were settled as recommended — and why the judge left launch
tags: [foodge, decision, monetization, storekit, catalogue]
date: 2026-11-30
ledger: D165, D166, D167, D168, D169, D170
---

# Monetization Q1–Q5 and Q7 settled

On 30 Nov 2026 the owner took the plan's recommendation on every open question except Q6, which
belongs to a Phase 1 unit (`docs/migrations/2026-10-23-monetization-phase-0.md`).

## What was decided

- **D165 (Q1).** A tip never changes the verdict or the dish. It gets a cosmetic "bribe accepted"
  stamp on the real verdict, next to D157's reaction and seal.
- **D166 (Q2).** Foodge+ at launch is the case file with streaks, one plant-based pack and alternate
  icons. **The alternative judge moves to Phase 1**, so launch ships no `FoodgeSchemaV2`.
- **D167 (Q3).** A pack may be partial and joins the pool automatically. The diet invariant is
  tested on base alone and on base + each pack.
- **D168 (Q4).** A refund locks features and deletes nothing.
- **D169 (Q5).** Demonstration mode shows Foodge+ unlocked and never touches StoreKit.
- **D170 (Q7).** Rotation is modulo the full catalogue including every pack, owned or not.

## Why it matters later

- The judge was the only launch item that needed a schema migration on TestFlight testers' V1
  stores. Taking it off the launch path removes the riskiest item. When WU-31 picks it up, the
  V1 → V2 migration test is its first acceptance item.
- D170 was checked against the code, not only the plan: with the base count as modulus,
  `DishSelection.rotatedIndex` would give a pack dish at index `i ≥ N` the same slot as base dish
  `i − N`, so ranks would tie. With the entitled-pool count, a purchase or refund would move
  tonight's pick — the jump D40 exists to prevent.
- WU-30-E was reshaped from "judge + icon" to alternate icons only. Where the icon is chosen in the
  UI was **not** decided; settle it with the owner before that unit writes code.

Related: [[free-history-hides-never-deletes]], [[entitlement-is-derived-never-persisted]].
