//
//  PurchaseRecord.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// The parts of a StoreKit transaction that entitlement depends on, as a plain value.
///
/// This is the test seam (D174): StoreKit's `Transaction` cannot be constructed in a test, and
/// `StoreKitTest` cannot be imported under the zero-warning gate (D173). Everything that decides
/// what the person owns runs against this value instead, and only `StoreKitTransactionSource`
/// builds one from a real transaction.
struct PurchaseRecord: Sendable {
    let productID: String
    let purchaseDate: Date
    let revocationDate: Date?
    /// Whether StoreKit verified the transaction's signature. An unverified record grants nothing
    /// and is never finished (D171).
    let isVerified: Bool
    /// Tells the App Store the transaction was handled.
    let finish: @Sendable () async -> Void
}
