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
/// Side by side where `ViewThatFits` finds room, so a day with both does not stack three inked
/// blocks above the dish; one above the other where it does not. Which it picks depends on the
/// container: in case detail's form the pair sits side by side with each title on two lines, while
/// the same pair unconstrained stacks (both rendered). Draws nothing on a day with neither.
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
                // The stamps tilt opposite ways, so their corners close in; at 16 they nearly touched
                // in Spanish at AX5 (rendered).
                VStack(spacing: 20) {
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
