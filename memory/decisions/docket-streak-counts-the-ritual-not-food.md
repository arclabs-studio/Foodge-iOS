---
title: The Foodge+ streak counts verdicts requested, never food
tags: [foodge, decision, history, monetization, voice]
date: 2026-12-09
ledger: D192, D193
---

# The docket streak counts the ritual, not food

## The conflict

D166 sells "the case file with streaks" and the Foodge+ sheet says *Every past verdict, plus
streaks.* But DESIGN.md and `HistoryListView` said History has **no counts and no streaks**:
scoring days of eating is the guilt framing D118 bans.

## Decision (owner, 9 Dec 2026)

A streak is **consecutive local days with a saved verdict** — how many days in a row the person
came before the judge. It never counts categories (no "3 Light in a row") and never food.

- Owners only (and demonstration mode). Shown at the top of History only when it is 2 or more.
- It ends today, or yesterday if today has no verdict yet, so it does not "break" before tonight.
- A broken streak shows nothing. No "keep it up", no loss message.

## Window (D193)

Free tier: today plus the 6 local days before it, device time zone, calendar day math. The locked
"case file" row shows only when something is actually hidden, with no count; it opens the Foodge+
sheet. Unreadable day keys are hidden for free users, shown to owners.

Related: [[free-history-hides-never-deletes]], [[entitlement-is-derived-never-persisted]].
Plan: `docs/migrations/2026-12-09-wu-30-d-case-file.md`.
