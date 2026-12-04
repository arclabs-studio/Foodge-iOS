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
    /// The bribes. Their identifiers still say `tip`: they were created before the rename (D185),
    /// and an App Store product identifier can never change.
    static let bribeSmall = "com.arclabs.foodge.tip.small"
    static let bribeMedium = "com.arclabs.foodge.tip.medium"
    static let bribeLarge = "com.arclabs.foodge.tip.large"

    /// The bribe a product identifier stands for, or `nil` for anything that is not a bribe.
    static func bribeTier(for productID: String) -> BribeTier? {
        switch productID {
        case bribeSmall: .small
        case bribeMedium: .medium
        case bribeLarge: .large
        default: nil
        }
    }

    /// The product a bribe tier is sold as — the inverse of ``bribeTier(for:)``.
    static func productID(for tier: BribeTier) -> String {
        switch tier {
        case .small: bribeSmall
        case .medium: bribeMedium
        case .large: bribeLarge
        }
    }
}
