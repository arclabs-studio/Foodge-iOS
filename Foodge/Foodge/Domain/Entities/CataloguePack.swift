//
//  CataloguePack.swift
//  Foodge
//
//  Created by ARC Labs Studio on 19/12/2026.
//

import Foundation

/// A set of extra variants inside existing dish families, joined to the pool by a Foodge+
/// feature (D167, D197).
///
/// A pack widens the pool and nothing else: there is no per-pack toggle, and the person still
/// never picks the dish (D138, D156).
enum CataloguePack: String, CaseIterable, Sendable {
    /// Six vegan variants, one in each Treat and Balanced family.
    case plantBased

    /// The Foodge+ feature that owns this pack.
    var feature: FoodgeFeature {
        switch self {
        case .plantBased: .plantBasedPack
        }
    }
}
