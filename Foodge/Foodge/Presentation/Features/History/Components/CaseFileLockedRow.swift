//
//  CaseFileLockedRow.swift
//  Foodge
//
//  Created by ARC Labs Studio on 09/12/2026.
//

import SwiftUI

/// The last row of a free History that hides older cases: it says they are kept and opens the
/// Foodge+ sheet (D176, D193).
///
/// It names no count — a number of hidden days would be a score of days eaten. It acts, so its
/// symbol wears the filled tile, the way Settings' rows do (D151).
@MainActor
struct CaseFileLockedRow: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("The case file", comment: "History: locked row that opens Foodge+ to show older verdicts")
                    Text(
                        "Older verdicts are kept. Foodge+ shows them all.",
                        comment: "History: detail under the locked case-file row; older cases are hidden, not deleted"
                    )
                    .font(.subheadline)
                    .formCaption()
                }
            } icon: {
                Image(systemName: FoodgeFeature.caseFile.symbolName)
            }
            .labelStyle(.settingsIcon)
        }
        .accessibilityHint(
            Text("Opens Foodge+", comment: "VoiceOver hint: the History case-file row opens the Foodge+ sheet")
        )
    }
}

#Preview(traits: .sizeThatFitsLayout, .sampleData) {
    List {
        Section {
            CaseFileLockedRow(action: {})
        }
    }
}
