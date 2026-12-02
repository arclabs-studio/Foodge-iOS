//
//  StoreProductID.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// The four In-App Purchase product identifiers, in one place.
///
/// They must equal the products in `Foodge.storekit` and in App Store Connect exactly (WU-30-I);
/// an identifier can never be reused once created there.
enum StoreProductID {
    /// Foodge+, the one non-consumable (D153).
    static let plus = "com.arclabs.foodge.plus"
    static let tipSmall = "com.arclabs.foodge.tip.small"
    static let tipMedium = "com.arclabs.foodge.tip.medium"
    static let tipLarge = "com.arclabs.foodge.tip.large"

    /// The tip a product identifier stands for, or `nil` for anything that is not a tip.
    static func tipTier(for productID: String) -> TipTier? {
        switch productID {
        case tipSmall: .small
        case tipMedium: .medium
        case tipLarge: .large
        default: nil
        }
    }
}
