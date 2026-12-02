---
title: StoreKitTest cannot be imported under warnings-as-errors — SKTestSession dropped
tags: [foodge, decision, storekit, testing, toolchain]
date: 2026-12-01
ledger: D173
---

# StoreKitTest breaks the zero-warning gate

**Finding (WU-30-A spike, 1 Dec 2026, Xcode 27.0, iOS 27.0 simulator SDK):** `import StoreKitTest`
fails before any test runs:

    SKTestTransaction.h:34: error: 'SKPaymentTransactionState' is deprecated: first deprecated in iOS 18.0
    failed to emit precompiled module … StoreKitTest

Apple's own header still uses the deprecated StoreKit 1 enum, and `SWIFT_TREAT_WARNINGS_AS_ERRORS =
YES` hands `-Werror` to the Clang importer when it builds the SDK module. So the question "does
`SKTestSession` work under Swift Testing?" was never reached — it is the import, not the test
framework.

**Decision (owner):** drop `SKTestSession`. No `-Wno-deprecated-declarations` carve-out. The fake
`TransactionSource` is the automated oracle; the real purchase path is a manual simulator check with
`Foodge.storekit` on the scheme, in WU-30-B.

**How to apply:** do not reach for `StoreKitTest` in this repo. Re-run the one-line import after an
SDK update — if Apple fixes the header, an end-to-end suite becomes possible again. Related:
[[unverified-transactions-stay-unfinished]], [[tip-prices-lowered]].
