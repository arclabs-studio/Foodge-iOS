//
//  DemonstrationEntitlements.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// Demonstration mode's entitlements: every Foodge+ feature owned, no bribes (D169).
///
/// A demonstration is a showcase, and what App Review may see, so it shows the paid features. It
/// holds no transaction source at all, so it cannot reach StoreKit or start a real transaction.
struct DemonstrationEntitlements: EntitlementProviding {
    /// No purchase or Restore row in a demonstration: there is no StoreKit behind it (D177).
    var offersPurchases: Bool {
        false
    }

    func current() async -> Entitlements {
        Entitlements(features: Set(FoodgeFeature.allCases), bribes: [])
    }

    /// Finishes at once: nothing in a demonstration ever changes what is owned.
    func updates() async -> AsyncStream<Entitlements> {
        AsyncStream { $0.finish() }
    }

    func restore() async throws {}

    /// Nothing to finish: a demonstration offers no purchase (D169, D177).
    func processUnfinished() async {}
}
