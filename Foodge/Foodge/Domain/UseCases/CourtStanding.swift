//
//  CourtStanding.swift
//  Foodge
//
//  Created by ARC Labs Studio on 11/12/2026.
//

import Foundation

/// Where a person stands before the judge, from the days they asked for a verdict (D194, D195).
///
/// Like ``DocketStreak`` it counts verdicts requested — the ritual — and never a category or a
/// dish (D118). Unlike the streak, a missed day changes nothing: the standing only falls when the
/// saved cases themselves are erased.
enum CourtStanding {
    /// The highest rank whose threshold `verdictDays` has reached; `nil` before the first verdict.
    static func rank(verdictDays: Int) -> CourtRank? {
        CourtRank.allCases.last { $0.threshold <= verdictDays }
    }

    /// The next threshold above `verdictDays`; `nil` once the top rank is reached.
    static func nextThreshold(after verdictDays: Int) -> Int? {
        CourtRank.allCases.first { $0.threshold > verdictDays }?.threshold
    }

    /// The 1-based position of `dayKey` among `dayKeys`, oldest first; `nil` when it is not one of
    /// them.
    ///
    /// Keys are zero-padded `yyyy-MM-dd` (``LocalDayKey``), so string order is date order. A later
    /// day never changes an earlier day's number. Case keys use the time zone of their evidence, so
    /// after travel a day can shift — the same accepted limit as D188.
    static func caseNumber(of dayKey: String, in dayKeys: Set<String>) -> Int? {
        guard dayKeys.contains(dayKey) else { return nil }
        return dayKeys.count { $0 <= dayKey }
    }

    /// The rank reached on that day: set only when the day's case number is exactly a threshold.
    static func milestone(of dayKey: String, in dayKeys: Set<String>) -> CourtRank? {
        guard let number = caseNumber(of: dayKey, in: dayKeys) else { return nil }
        return CourtRank.allCases.first { $0.threshold == number }
    }
}
