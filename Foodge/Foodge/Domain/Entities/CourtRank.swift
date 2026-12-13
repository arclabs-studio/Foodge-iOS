//
//  CourtRank.swift
//  Foodge
//
//  Created by ARC Labs Studio on 11/12/2026.
//

import Foundation

/// A person's standing before the judge: six ranks, climbed by days with a saved verdict (D194).
///
/// The raw value is the position on the ladder. A rank is decoration — it reaches no rule, no dish
/// and no entitlement — and it only goes up: the free window hides cases without deleting them
/// (D155), so the one thing that resets it is the person erasing their local data.
enum CourtRank: Int, CaseIterable, Comparable, Sendable {
    case firstHearing = 1
    case courtRegular
    case kitchenClerk
    case pantryBailiff
    case tableCounsel
    case honoraryJudge

    /// How many days with a saved verdict reach this rank.
    var threshold: Int {
        switch self {
        case .firstHearing: 1
        case .courtRegular: 5
        case .kitchenClerk: 15
        case .pantryBailiff: 30
        case .tableCounsel: 60
        case .honoraryJudge: 100
        }
    }

    static func < (lhs: CourtRank, rhs: CourtRank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
