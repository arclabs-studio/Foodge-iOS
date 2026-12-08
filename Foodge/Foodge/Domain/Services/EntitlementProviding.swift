//
//  EntitlementProviding.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// Where screens learn what the person owns.
///
/// The live implementation reads StoreKit; demonstration and preview modes answer with fixed
/// values through this same protocol (D161, D169), so no view model ever names StoreKit.
protocol EntitlementProviding: Sendable {
    /// Whether this provider can reach the App Store, so whether buying and Restore are offered at
    /// all. The provider answers rather than the screen, so the purchase rows cannot drift from
    /// the session: a demonstration cannot reach StoreKit and says so (D169, D177).
    var offersPurchases: Bool { get }

    /// What is owned now, derived fresh on every call.
    func current() async -> Entitlements

    /// A new value after every handled transaction update or restore. No initial value: call
    /// ``current()`` for that.
    func updates() async -> AsyncStream<Entitlements>

    /// Re-syncs with the App Store. Only ever in response to an explicit user action — Apple
    /// says so for `AppStore.sync()`.
    ///
    /// - Throws: ``FoodgeError/restoreCancelled`` when the person cancelled, or
    ///   ``FoodgeError/restoreFailed`` for anything else (D178).
    func restore() async throws

    /// Handles a purchase that just finished in a StoreKit view: finishes every verified
    /// transaction the App Store is still holding, then reports what is owned through
    /// ``updates()``. An unverified one is left unfinished and grants nothing (D171, D189).
    func processUnfinished() async
}
