//
//  SampleStanding.swift
//  Foodge
//
//  Created by ARC Labs Studio on 11/12/2026.
//

import Foundation

/// Court standings for previews (D194): one partway up the ladder, and the top of it.
enum SampleStanding {
    /// Twelve days with a verdict: past the second rank, with the third still ahead.
    static let climbing = (rank: CourtRank.courtRegular, count: 12, nextThreshold: Int?.some(15))

    /// The top rank, where there is no next threshold to show.
    static let top = (rank: CourtRank.honoraryJudge, count: 128, nextThreshold: Int?.none)

    /// The rank a milestone stamp names in previews.
    static let milestone = CourtRank.kitchenClerk
}
