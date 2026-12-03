---
title: A cancelled Restore is not a failure, and a Restore that found nothing says so
tags: [foodge, decision, storekit, purchases, copy]
date: 2026-12-03
ledger: D176, D177, D178, D179
---

# Restore: cancel, failure and "nothing found" are three different answers

## What happened

WU-30-B adds the first purchase UI. Planning it on 3 Dec 2026 surfaced two places where the
screen could claim more than happened.

## Decisions (taken with the owner, 3 Dec 2026)

- **D178** — `AppStore.sync()` can be cancelled by the person (it may show an Apple Account
  sign-in). Apple's `sync()` page names **no errors at all**. We map `StoreKitError.userCancelled`
  to `FoodgeError.restoreCancelled` (back to idle, no message) and everything else to
  `restoreFailed`. This rests on an undocumented behaviour, so it is **proved by hand** in the
  simulator walk; if a cancel throws anything else, stop the unit.
- **D179** — "Purchases restored." would show after a sync that found nothing. The success line
  branches on what is owned after the sync: "Foodge+ restored." or "Nothing to restore on this
  Apple Account."
- **D177** — `EntitlementProviding.offersPurchases` hides the rows in demonstration mode; the
  provider that cannot reach StoreKit is the one that says so (D169).
- **D176** — Settings is the only entry point in B; locked-feature entry points come with D/E/F.

## Why

A person who cancelled must not be told the App Store was unreachable, and a person with nothing
to restore must not be told something was restored. Same rule as Health's "no readable data":
say what is known, nothing more.

Related: [[unverified-transactions-stay-unfinished]].

## Later the same day (D180, D181)

- **D181** narrowed two approved lines after audits: "Foodge+ restored." became "Foodge+ is on this
  Apple Account." (it showed even when nothing was restored), and the footer says the *category*,
  not the *verdict*, never changes — the plant-based pack can change which dish appears.
- **D180** is a release gate, not code: the sheet sells features B does not build, so no build with B
  goes to TestFlight or review before WU-30-D/E/F. Lesson: a purchase screen that lands before
  its features is an App Review 3.1.1 risk — sequence the release, or gate the row.

## Proved by hand (3 Dec 2026, evening)

The local `Foodge.storekit` session **does** show a "Sign in with Apple Account" prompt on Restore
(Cancel / OK, "[Environment: Xcode]"), so D178 needed no device: cancelling left no message and no
spinner. The three outcomes look different on screen — "Nothing to restore…" if `sync()` returned
normally, "Restore didn't finish…" for any other error, nothing at all only for `userCancelled` — so a
blank screen after Cancel is real evidence. Sandbox and production remain untested.
