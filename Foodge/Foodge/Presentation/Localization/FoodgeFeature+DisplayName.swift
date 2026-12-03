//
//  FoodgeFeature+DisplayName.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

extension FoodgeFeature {
    /// The feature's name, for the Foodge+ sheet's list.
    var displayName: LocalizedStringResource {
        switch self {
        case .caseFile:
            LocalizedStringResource("The full case file", comment: "Foodge+ feature: unlimited history")
        case .plantBasedPack:
            LocalizedStringResource("Plant-based dishes", comment: "Foodge+ feature: the plant-based dish pack")
        case .alternateIcons:
            LocalizedStringResource("New app icons", comment: "Foodge+ feature: alternate app icons")
        }
    }

    /// One line under the name, or `nil` where the name says it all.
    var detail: LocalizedStringResource? {
        switch self {
        case .caseFile:
            LocalizedStringResource("Every past verdict, plus streaks.", comment: "Foodge+ feature detail: the full case file")
        case .plantBasedPack:
            LocalizedStringResource(
                "More dishes in the pool. You still never pick.",
                comment: "Foodge+ feature detail: the pack widens the pool the judge picks from (D138)"
            )
        case .alternateIcons:
            nil
        }
    }
}
