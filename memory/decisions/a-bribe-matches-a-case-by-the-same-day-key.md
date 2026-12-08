---
title: A bribe matches a case by the same day key, and what that costs after travel
tags: [foodge, decision, storekit, purchases, dates]
date: 2026-12-04
ledger: D186, D187, D188
---

# A bribe matches a case by the same day key

## What happened

WU-30-C shows a standing bribe on the case of the day it was bought: a reaction on the verdict
screen's jar, a "bribe accepted" stamp, and a "Court benefactor" seal in History. WU-30-A had stored
the bribe's day as `day: Date` (local midnight from `calendar.startOfDay`), while cases are filed
under a `"yyyy-MM-dd"` string from `PersistenceActor.localDayKey(for:)`. Matching one to the other
would have needed a second notion of "which day".

## Decisions

- **D186** — `BribeRecord.day: Date` becomes `localDayKey: String`. The derivation moves out of
  `PersistenceActor` into `Domain/Entities/LocalDayKey.key(for:in:)`; `EvidenceSnapshot.localDayKey`
  wraps it for cases (the evidence's own time zone, `.gmt` fallback as before) and
  `StoreKitEntitlementService.derive` uses it with the injected calendar's time zone. One function,
  one string, compared with `==`. Several bribes on one day show the biggest tier
  (`Sequence<BribeRecord>.standingTier(on:)`, `BribeTier: Comparable` by a `switch` rank — **not**
  the `String` raw value, which would sort `large < medium < small`).
- **D187** — `BribeJarCard` is the second Presentation file importing StoreKit, for `ProductView`
  only, widening D182. No purchase handler: a completed bribe arrives via `Transaction.updates`.
  *(Amended by D189: the card now sets `onInAppPurchaseCompletion`; see
  `troubleshooting/productview-purchases-never-reach-transaction-updates.md`.)*
- **D188 (known limit, accepted)** — a bribe's key uses the device time zone *when entitlements are
  read*; a case uses its evidence's time zone *when it was decided*. After travel across a date line
  the stamp can land on a neighbouring day. Cosmetic only; fixing it would mean storing a zone per
  purchase, which D161 (store nothing) forbids.

## Why

The owner settled on 3 Dec 2026 that the reaction is **derived from state** (it survives relaunch and
goes away after a refund) and that the stamp shows on the verdict and on the case hero. Deriving
from the same key is what makes "goes away after a refund" free: a revoked bribe drops out of
`Entitlements.bribes`, so every decoration keyed on it disappears at the next update.

## Gotcha found on the way

A test helper `enum Line: CustomStringConvertible { var description: String { "\(self)" } }`
recursed forever (string interpolation calls `description`). Swift Testing stringifies parameterized
arguments while **planning** the run, so the stack overflow killed the test host before any test ran:
`RunAllTests` reported every new test as `No result` with no error, while old tests in the same files
passed. The crash was only visible in the console log (`EXC_BAD_ACCESS … stack guard`). If new tests
come back `No result` on the simulator, grep the console log for `"exception"` before blaming the
runner.
