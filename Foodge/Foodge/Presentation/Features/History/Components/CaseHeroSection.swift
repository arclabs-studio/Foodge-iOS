//
//  CaseHeroSection.swift
//  Foodge
//
//  Created by ARC Labs Studio on 10/10/2026.
//

import SwiftUI

/// The top of case detail: the verdict's stamp and dish, standing still (D145).
///
/// The same parts the verdict reveals — `VerdictStampSection`, `DishHeroView`, `DishTitleView` — with
/// no reveal and no confetti: a filed case is read, not announced. It shows the dish that day named;
/// the stored runner-up was never chosen, so it stays off the screen.
@MainActor
struct CaseHeroSection: View {
    let category: DinnerCategory
    let isProvisional: Bool
    let variantID: String
    let family: DishFamily
    /// A bribe stands for this day: the seal and the "bribe accepted" stamp, as on the verdict (D165).
    let isBribed: Bool
    /// The court rank reached on this day, as on the verdict (D195); `nil` on any other day.
    let milestone: CourtRank?

    var body: some View {
        Section {
            VStack(spacing: 16) {
                VerdictStampSection(category: category, isProvisional: isProvisional)
                if isBribed {
                    BribeAcceptedStamp()
                    CourtBenefactorSeal()
                }
                if let milestone {
                    CourtMilestoneStamp(rank: milestone)
                }
                DishHeroView(family: family)
                DishTitleView(variantID: variantID, family: family)
            }
            .frame(maxWidth: .infinity)
        }
        .listRowBackground(Color.clear)
    }
}

#Preview(traits: .sampleData) {
    Form {
        CaseHeroSection(
            category: SampleDecisions.balancedVerdict.category,
            isProvisional: SampleDecisions.balancedVerdict.isProvisional,
            variantID: SampleDecisions.dishOutcome.variantID,
            family: SampleDecisions.dishOutcome.family,
            isBribed: false,
            milestone: nil
        )
    }
}

#Preview("Longest name", traits: .sampleData) {
    Form {
        CaseHeroSection(
            category: SampleDecisions.treatVerdict.category,
            isProvisional: SampleDecisions.treatVerdict.isProvisional,
            variantID: SampleDecisions.longestNameDishOutcome.variantID,
            family: SampleDecisions.longestNameDishOutcome.family,
            isBribed: true,
            milestone: SampleStanding.milestone
        )
    }
}
