---
title: ProductView purchases did not reach Transaction.updates — handled explicitly since D189
tags: [foodge, troubleshooting, storekit, purchases]
date: 2026-12-04
ledger: D182, D187 (assumption), D189 (fix), D190 (deferred), WU-30-C
---

# ProductView purchases did not reach `Transaction.updates`

## What happened

WU-30-B and WU-30-C put `ProductView` on screen with **no `onInAppPurchaseCompletion` handler**,
relying on a completed purchase arriving through `Transaction.updates`, where
`StoreKitEntitlementService` finishes it and broadcasts (D182, D187).

The owner's screen recording on 4 Dec 2026 (iPhone 18 Pro simulator, iOS 27.0, `Foodge.storekit`)
showed it failing twice: a bribe bought with *You're all set* left the jar on the pitch with no
stamp, and Foodge+ showed *Owned* only after **Restore**.

## What the docs say — and what the app did

Apple's page for `onInAppPurchaseCompletion(perform:)` says: *"By default, transactions from
successful in-app store view purchases will be emitted from `Transaction.updates`."* Apple's
"Getting started with In-App Purchase using StoreKit views" sample relies on exactly that, plus a
`Transaction.unfinished` sweep at startup. So the original design matched Apple's documentation.

A first diagnosis quoted `Transaction.updates`' summary ("outside the app or on other devices") as
proof that the design could never work. **That was wrong**; the modifier page contradicts it. Read
every page that touches the path before concluding.

A probe run settled it (temporary `Logger` lines, state labels only, removed afterwards):

- `PROBE source.updates iterating` at launch: the listener was subscribed.
- Owner bought a small bribe at 20:41:47: **no `source.update` line** — `Transaction.updates`
  emitted nothing.
- At the one relaunch observed, nothing was redelivered either, although the earlier purchases had never been
  finished. `AppLaunch`'s comment claiming unfinished transactions are redelivered on `updates`
  was false here too.
- `current()` still saw everything (`vm.apply plus=true bribes=1`), because `currentEntitlements`
  and `Transaction.all` include unfinished transactions.

Whether this is a simulator/StoreKit-testing quirk or holds in sandbox and production is
**not known**. D189 does not depend on the answer.

## The fix (D189)

- `.onInAppPurchaseCompletion` on `BribeJarCard` and `FoodgePlusProductSection`. The view maps
  StoreKit's result to `PurchaseOutcome` and hands that to `FoodgePlusViewModel`, which never
  names StoreKit.
- On a completed or pending outcome, `processUnfinished()` sweeps `Transaction.unfinished`,
  finishes the verified ones, and broadcasts.
- The listener sweeps `Transaction.unfinished` once at launch, as Apple's sample does.
- Setting the handler replaces StoreKit's own error alert, so `PurchaseFailureAlert` shows
  owner-approved copy.
- A success whose transaction fails verification maps to `.failed` and shows that alert, not
  silence after a possible charge (owner, 8 Dec 2026).
- The follow-up runs on SwiftUI's task. A cancelled task broadcasts and applies nothing: StoreKit's
  sequences end early under cancellation, so the read could be falsely empty
  (`arc-audit-concurrency` MAJOR, 8 Dec 2026).
- Still open (D190): refunds and Ask to Buy approvals while the app is open depend on `updates`;
  a foreground re-read is deferred to its own unit.
- Bribes now rely on finished consumables staying in `Transaction.all`
  (`SKIncludeConsumableInAppPurchaseHistory`). Prove it by walk: buy, force-quit, relaunch.

## Why every test and audit stayed green

The service tests drive a fixture `TransactionSource` whose `updates()` stream the test pushes into
by hand. The fixture behaves the way the comment *claimed* StoreKit behaves, so no test could fail
on this. `arc-audit-concurrency` flagged the claim as unproven (MINOR). Only a real purchase in a
running app could settle it.

## Lessons

- A comment that names a framework delivery path is a claim about the platform. Prove it with a
  probe on the running app before the unit closes, not only with the docs.
- `RunProject` + `GetConsoleOutput { outputType: "oslog" }` works for probes when
  DeviceInteraction is broken. The owner taps; the log answers. The default `outputType` returned
  nothing at first; `oslog` did.
