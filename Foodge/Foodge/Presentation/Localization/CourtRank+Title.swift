//
//  CourtRank+Title.swift
//  Foodge
//
//  Created by ARC Labs Studio on 11/12/2026.
//

import Foundation

extension CourtRank {
    /// The rank's name, as the standing row and the milestone stamp show it (D194).
    ///
    /// A role in the court, never a remark on the person: no title praises discipline or worth
    /// (D118).
    var title: LocalizedStringResource {
        switch self {
        case .firstHearing:
            LocalizedStringResource("First Hearing", comment: "Court rank reached with the first verdict (D194)")
        case .courtRegular:
            LocalizedStringResource("Court Regular", comment: "Court rank reached at 5 days with a verdict (D194)")
        case .kitchenClerk:
            LocalizedStringResource(
                "Clerk of the Kitchen",
                comment: "Court rank reached at 15 days with a verdict (D194)"
            )
        case .pantryBailiff:
            LocalizedStringResource(
                "Bailiff of the Pantry",
                comment: "Court rank reached at 30 days with a verdict (D194)"
            )
        case .tableCounsel:
            LocalizedStringResource(
                "Counsel at the Table",
                comment: "Court rank reached at 60 days with a verdict (D194)"
            )
        case .honoraryJudge:
            LocalizedStringResource("Honorary Judge", comment: "Court rank reached at 100 days with a verdict (D194)")
        }
    }

    /// What VoiceOver reads for the milestone stamp, and what is announced when it appears (D195).
    ///
    /// The stamp shows the title and the case number as two lines; read as one element they need the
    /// words that say what the stamp is.
    var milestoneLabel: LocalizedStringResource {
        LocalizedStringResource(
            "Rank reached: \(title), Case No. \(threshold)",
            comment: "VoiceOver label of the milestone stamp: rank title, then the case number (D195)"
        )
    }
}
