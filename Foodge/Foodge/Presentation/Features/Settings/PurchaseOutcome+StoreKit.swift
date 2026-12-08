//
//  PurchaseOutcome+StoreKit.swift
//  Foodge
//
//  Created by ARC Labs Studio on 04/12/2026.
//

import StoreKit

extension PurchaseOutcome {
    /// Reads the result `onInAppPurchaseCompletion` hands a StoreKit view (D189).
    ///
    /// A cancel can arrive either as `.userCancelled` or as `StoreKitError.userCancelled`; both are
    /// a person backing out, never a failure (same reading as Restore, D178). A transaction that
    /// fails verification grants nothing (D171), so it reads as failed and the person sees the
    /// failure alert rather than nothing at all (D189). A purchase result
    /// StoreKit adds later is treated as completed: the follow-up only checks for unfinished
    /// transactions, which grants nothing that is not there.
    init(_ result: Result<Product.PurchaseResult, any Error>) {
        switch result {
        case .success(.success(.verified)):
            self = .completed
        case .success(.success(.unverified)):
            self = .failed
        case .success(.pending):
            self = .pending
        case .success(.userCancelled):
            self = .cancelled
        case .success:
            self = .completed
        case .failure(StoreKitError.userCancelled):
            self = .cancelled
        case .failure:
            self = .failed
        }
    }
}
