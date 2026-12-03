//
//  FoodgeFeatureRow.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import SwiftUI

/// One Foodge+ feature: its name, a line under it where it has one, and a symbol that informs
/// rather than acts (D151).
///
/// At accessibility sizes the symbol is left out, as `ReasonLabel` does: beside a two-line title it
/// pushed the first line of the detail in from the edge and left the rest flush, a ragged block at
/// AX 5. It says nothing the name does not.
@MainActor
struct FoodgeFeatureRow: View {
    let feature: FoodgeFeature

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                text
            } else {
                Label {
                    text
                } icon: {
                    InformativeSymbol(name: feature.symbolName)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(feature.displayName)
            if let detail = feature.detail {
                Text(detail)
                    .font(.subheadline)
                    .formCaption()
            }
        }
    }
}

#Preview(traits: .sizeThatFitsLayout, .sampleData) {
    Form {
        FoodgeFeatureRow(feature: .plantBasedPack)
    }
}
