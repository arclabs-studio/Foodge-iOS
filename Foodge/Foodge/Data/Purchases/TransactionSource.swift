//
//  TransactionSource.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// Where purchase records come from: StoreKit in the app, a scripted fixture in tests.
protocol TransactionSource: Sendable {
    /// The latest transaction for each non-consumable the person is entitled to.
    func currentEntitlements() async -> [PurchaseRecord]

    /// Every consumable (bribe) transaction, finished or not, refunded or not.
    func consumableHistory() async -> [PurchaseRecord]

    /// Transactions created or changed while the app runs. Not relied on for purchases made in a
    /// StoreKit view, nor for redelivering unfinished ones at launch (D189).
    func updates() async -> AsyncStream<PurchaseRecord>

    /// Every transaction not yet finished, verified or not.
    func unfinished() async -> [PurchaseRecord]

    /// Re-syncs with the App Store.
    func sync() async throws
}
