//
//  FoodgeFeature.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// What Foodge+ unlocks at launch (D166).
///
/// Every case is owned together: Foodge+ is one non-consumable, so there is no per-feature
/// purchase. None of these may reach the rule or the dish beyond widening the pool a pack adds to
/// (D138, D156). The alternative judge joins in WU-31, with the schema change it needs.
enum FoodgeFeature: String, CaseIterable, Hashable, Sendable {
    /// Unlimited history, streaks and summaries; the free tier shows the last 7 days (D155).
    case caseFile
    /// The plant-based catalogue pack, joining the pool automatically (D156, D167).
    case plantBasedPack
    /// Alternate app icons.
    case alternateIcons
}
