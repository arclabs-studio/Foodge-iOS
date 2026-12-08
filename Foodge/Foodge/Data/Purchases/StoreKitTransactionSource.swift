//
//  StoreKitTransactionSource.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation
import StoreKit

/// The one place Foodge reads StoreKit's transactions.
///
/// It decides nothing about what a record *grants*: it turns each `VerificationResult<Transaction>`
/// into a ``PurchaseRecord`` and leaves those rules to ``StoreKitEntitlementService``, where a test
/// can reach them. It does choose which transactions are bribe history (`productType ==
/// .consumable`), and which StoreKit error is a cancelled Restore (D178). No automated test covers
/// this file (D173); it is checked by hand: WU-30-B, and `unfinished()` in the WU-30-C walk (D189).
struct StoreKitTransactionSource: TransactionSource {
    func currentEntitlements() async -> [PurchaseRecord] {
        var records: [PurchaseRecord] = []
        for await result in Transaction.currentEntitlements {
            records.append(Self.record(from: result))
        }
        return records
    }

    /// Reads `Transaction.all`, which keeps finished consumables only because
    /// `SKIncludeConsumableInAppPurchaseHistory` is `YES` in the app's Info.plist (D157).
    func consumableHistory() async -> [PurchaseRecord] {
        var records: [PurchaseRecord] = []
        for await result in Transaction.all where result.unsafePayloadValue.productType == .consumable {
            records.append(Self.record(from: result))
        }
        return records
    }

    func unfinished() async -> [PurchaseRecord] {
        var records: [PurchaseRecord] = []
        for await result in Transaction.unfinished {
            records.append(Self.record(from: result))
        }
        return records
    }

    func updates() -> AsyncStream<PurchaseRecord> {
        AsyncStream { continuation in
            let listener = Task {
                for await result in Transaction.updates {
                    continuation.yield(Self.record(from: result))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in listener.cancel() }
        }
    }

    /// Apple's `AppStore.sync()` page names no errors. A cancel is taken to arrive as
    /// `StoreKitError.userCancelled`, the one cancel case `StoreKitError` declares. That is not
    /// documented for `sync()`; it was confirmed by hand in the Xcode StoreKit environment, not in
    /// sandbox or production (D178). Nothing of StoreKit's own error leaves this file.
    func sync() async throws {
        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            throw FoodgeError.restoreCancelled
        } catch {
            throw FoodgeError.restoreFailed
        }
    }

    /// The payload is read even when unverified so the service can see it and refuse it; the
    /// verification outcome travels with it as `isVerified`.
    private static func record(from result: VerificationResult<Transaction>) -> PurchaseRecord {
        let transaction = result.unsafePayloadValue
        let isVerified = if case .verified = result { true } else { false }
        return PurchaseRecord(
            productID: transaction.productID,
            purchaseDate: transaction.purchaseDate,
            revocationDate: transaction.revocationDate,
            isVerified: isVerified,
            finish: { await transaction.finish() }
        )
    }
}
