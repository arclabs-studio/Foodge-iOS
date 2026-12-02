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
    /// What is owned now, derived fresh on every call.
    func current() async -> Entitlements

    /// A new value after every handled transaction update or restore. No initial value: call
    /// ``current()`` for that.
    func updates() async -> AsyncStream<Entitlements>

    /// Re-syncs with the App Store. Only ever in response to an explicit user action — Apple
    /// says so for `AppStore.sync()`.
    func restore() async throws
}
