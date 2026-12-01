---
title: WU-30-A — StoreKit 2 entitlement foundation
tags: [foodge, session, storekit, monetization, concurrency, testing]
date: 2026-12-01
ledger: WU-30-A, D171–D175
---

# WU-30-A — StoreKit 2 foundation (no UI)

**Outcome:** closed green — 0 warnings, 485/485 (from 435). Domain `Entitlements` /
`EntitlementProviding`; Data `StoreKitEntitlementService` (actor) over a `TransactionSource` seam;
`DemonstrationEntitlements`; `AppLaunch` starts the listener once; `SKInclude…` in the built plist.

## Decisions taken in the session
- D171 unverified → ignored, never finished (owner).
- D172 tips 0.99 / 1.99 / 2.99 € (owner, while making `Foodge.storekit`).
- D173 `StoreKitTest` unusable under warnings-as-errors → no `SKTestSession` (owner declined a
  `-Wno-deprecated-declarations` carve-out).
- D174 the `PurchaseRecord` seam; finish-then-broadcast.
- D175 Foodge+ not Family Shareable (owner).

## Lessons
- **The spike failed at `import`, not at the test framework.** Apple's own `SKTestTransaction.h`
  uses a deprecated StoreKit 1 enum, and Swift's warnings-as-errors reaches the Clang importer. See
  [[storekittest-breaks-the-zero-warning-gate]].
- **`AddInfoPlist` on a generated-plist target creates an `Info.plist` file**, an `INFOPLIST_FILE`
  setting and a synchronized-folder exception, and flips `Foodge-InfoPlist.xcstrings` entries to
  `stale`. Returned `result: true` with a "not recognized" note — D26 again: read the built plist.
- **A synchronized folder plus an explicit reference = two routes into the target.** Unticking the
  explicit one left the file shipping; only the in-folder untick (a membership exception) removed it.
  Confirm with `GetBuildLog {severity: remark, pattern: <file>}` — an up-to-date bundle keeps stale
  copies, so delete and rebuild before trusting `ls`.
- **The concurrency auditor found a real refund bug:** overlapping derivations (update + Restore)
  could resume out of order and leave a stale "owns Foodge+". Fixed with a broadcast generation
  counter, pinned by a gated-fixture test that fails when the guard is removed.
- **Adding a defaulted production dependency to an injectable initialiser silently made old tests
  non-hermetic** — `DemonstrationSessionTests` started a real `Transaction.updates` listener. Two
  auditors caught it. When adding a default, grep every test construction site.
- **Broadcast-then-finish made "finished once" tests racy**; finish-then-broadcast turned the
  broadcast into a deterministic "handled" signal.
- One mutation run reported a suite passing that times out alone — unexplained; not used as evidence.

Related: [[unverified-transactions-stay-unfinished]], [[tip-prices-lowered]].
