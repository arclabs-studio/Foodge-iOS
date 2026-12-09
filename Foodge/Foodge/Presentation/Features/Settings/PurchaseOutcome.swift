//
//  PurchaseOutcome.swift
//  Foodge
//
//  Created by ARC Labs Studio on 04/12/2026.
//

import Foundation

/// How a purchase started from a StoreKit view ended, with StoreKit's own types left behind in
/// the view that received them, so ``FoodgePlusViewModel`` never names StoreKit (D182, D189).
enum PurchaseOutcome: Hashable, Sendable {
    /// The App Store returned a verified transaction. Granting stays the entitlement service's
    /// call, not this value's.
    case completed
    /// Waiting on someone else, such as Ask to Buy.
    case pending
    /// The person backed out. Not a failure, so nothing is shown.
    case cancelled
    /// The App Store could not complete the purchase, or returned a transaction that failed
    /// verification and so grants nothing (D171).
    case failed
}
