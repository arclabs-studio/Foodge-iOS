//
//  FoodgePlusFeaturesSection.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import SwiftUI

/// What Foodge+ adds, in our own words. Informs only, so the symbols take the muted colour, never
/// the tint (D151).
@MainActor
struct FoodgePlusFeaturesSection: View {
    var body: some View {
        Section {
            Text(
                "Extra evidence for the court. The verdict stays the judge’s.",
                comment: "Foodge+ sheet lead line, above the feature list"
            )
            ForEach(FoodgeFeature.allCases, id: \.self) { feature in
                FoodgeFeatureRow(feature: feature)
            }
        }
    }
}

#Preview(traits: .sizeThatFitsLayout, .sampleData) {
    Form {
        FoodgePlusFeaturesSection()
    }
}
