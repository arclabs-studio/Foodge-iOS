//
//  CaseStampsRow.swift
//  Foodge
//
//  Created by ARC Labs Studio on 16/12/2026.
//

import SwiftUI

/// The small stamps under a verdict's category stamp: "bribe accepted" (D165) and the court rank
/// reached that day (D195).
///
/// Side by side where both fit, so a day with both does not stack three inked blocks above the dish;
/// one above the other where they do not — narrow screens, long titles, large type. Draws nothing
/// on a day with neither.
@MainActor
struct CaseStampsRow: View {
    let isBribed: Bool
    let milestone: CourtRank?

    var body: some View {
        if isBribed || milestone != nil {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    stamps
                }
                VStack(spacing: 16) {
                    stamps
                }
            }
        }
    }

    @ViewBuilder private var stamps: some View {
        if isBribed {
            BribeAcceptedStamp()
                .transition(.opacity)
        }
        if let milestone {
            CourtMilestoneStamp(rank: milestone)
                .transition(.opacity)
        }
    }
}

#Preview(traits: .sampleData) {
    CaseStampsRow(isBribed: true, milestone: SampleStanding.milestone)
        .padding()
        .background { StageBackground(accent: Color(DinnerCategory.treat.tint)) }
}

#Preview("Short rank", traits: .sampleData) {
    CaseStampsRow(isBribed: true, milestone: SampleStanding.climbing.rank)
        .padding()
        .background { StageBackground(accent: Color(DinnerCategory.treat.tint)) }
}
