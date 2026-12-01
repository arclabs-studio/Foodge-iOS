---
title: An unverified StoreKit transaction is ignored and never finished
tags: [foodge, decision, storekit, monetization]
date: 2026-12-01
ledger: D171
---

# Unverified transactions stay unfinished

**Decision (owner, 1 Dec 2026):** a `VerificationResult.unverified` transaction grants no feature,
counts as no tip, and is **not** passed to `finish()`.

**Why:** Apple documents no rule. `Transaction.currentEntitlements` says only "handle unverified
transactions based on your business model". Apple's *Getting started with In-App Purchase using
StoreKit views* sample `return`s on `.unverified` before any `finish()`. Leaving it unfinished means
StoreKit re-delivers it, so a transient verification failure can still unlock later; finishing it
would lose that for good.

**How to apply:** `StoreKitTransactionSource` hands an unverified record to the service with
`isVerified == false`; `StoreKitEntitlementService` must skip both the grant and the `finish` for it.
A test pins "unverified → not finished". See [[monetization-open-questions-settled]].
