//
//  Entitlements.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// What the person owns right now.
///
/// Always derived from the App Store's own records, never stored (D161), so a refund applies
/// itself at the next update and there is no stored flag to migrate or tamper with.
struct Entitlements: Equatable, Sendable {
    let features: Set<FoodgeFeature>
    /// Bribes that still stand, oldest first.
    let bribes: [BribeRecord]

    /// Nothing bought, or everything refunded.
    static let free = Entitlements(features: [], bribes: [])

    func owns(_ feature: FoodgeFeature) -> Bool {
        features.contains(feature)
    }

    /// The catalogue packs whose feature is owned. Empty for ``free``.
    var ownedPacks: Set<CataloguePack> {
        Set(CataloguePack.allCases.filter { owns($0.feature) })
    }
}
