---
title: Foodge+ is not Family Shareable
tags: [foodge, decision, storekit, monetization]
date: 2026-12-01
ledger: D175
---

# Foodge+ is not Family Shareable

**Decision (owner, 1 Dec 2026):** Family Sharing stays off for `com.arclabs.foodge.plus` —
`familyShareable: false` in `Foodge.storekit`, and off when the product is created in App Store
Connect (WU-30-I).

**Why:** Apple allows turning Family Sharing on later but never off, so off is the reversible
default. The code grants whatever `currentEntitlements` reports, so the App Store Connect switch is
what actually decides it — the app needs no change either way.

**How to apply:** when creating the IAP in App Store Connect, leave Family Sharing unticked. See
[[tip-prices-lowered]] for the other WU-30-I product facts.
