---
title: Gamification counts the ritual and pays out decoration; it never counts food
tags: [foodge, decision, gamification, history, voice]
date: 2026-12-11
ledger: D194, D195, D196
---

# Gamification counts the ritual, never the food

## What happened

The owner asked how gamification could fit Foodge. The app already had a docket streak (D192,
Foodge+ only, resets, silent when broken), bribe stamps and 8 tap quips. Six ideas were weighed.

## Decision (taken with the owner, 11 Dec 2026)

Build **court standing** as WU-32: a rank that a missed day never lowers, milestone stamps, and tap quips that
unlock by rank. Free on every tier.

- **D194** — standing = distinct local days with a saved revision; rank = highest threshold reached
  in 1 / 5 / 15 / 30 / 60 / 100. Counted over every stored case, never the free window.
- **D195** — a day's case number is its key's position among all verdict-day keys; on a threshold
  the verdict and the filed case carry a stamp. Derived, nothing stored, **no schema change**.
  Narrows D193: the lock row still names no count, the standing does.
- **D196** — the tap deck is the quips unlocked at the person's rank; no standing means the 8
  starter lines. `JudgeReaction` defaults to the starter deck (fail-closed).

## Why

- A rank that a missed day cannot lower rewards coming back without punishing a missed day. The streak cannot do
  that, and it is owner-only.
- Free, because the people who most need a reason to return are the ones who have not paid (D159).
- Cases are created only for today, and the free window hides them without deleting them (D155),
  so position is stable without storage. Erasing local data in Settings is the one reset: it
  deletes the cases, and the tabs — and the standing — are rebuilt after it.

## What was rejected, and why it stays rejected

- Points or badges for Light verdicts, low intake or high activity — rewards eating less.
- Badges from reason codes (`shortSleep`) — judges the person's body (D118).
- Streak freezes and "don't lose your streak" pushes — loss framing; reminder copy stays generic.
- Leaderboards — compare bodies by proxy.
- A dish-family passport — `DESIGN.md` bans counts of food, and the person cannot steer the dish,
  so it would be a collection decided by luck.

Kept for later, not rejected: a shareable verdict card, the monthly recap (D156), a judge wardrobe
(needs new art).

## The test-oracle change

`JudgeReactionTests` used `JudgeQuip.allCases` as the oracle for a fresh judge's deck. D196 changes
that rule, so the tests are rewritten first by `arc-test-engineer`. The owner approved this
explicitly: it is a changed rule with a decision number, not a test edited to pass.

## How to apply

Before adding any game mechanic, ask two things: does it count something other than "a verdict was
requested", and can it change which dish is reachable? Either yes means it does not ship.
