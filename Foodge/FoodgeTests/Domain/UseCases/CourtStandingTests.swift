//
//  CourtStandingTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 11/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// Court standing (D194, D195): the rank is the highest threshold of 1 / 5 / 15 / 30 / 60 / 100 reached by the
/// number of distinct verdict days, and a day's case number is its position among all verdict-day keys.
/// Rank cases are identified by `rawValue` and `threshold` only, so the suite survives the titles being named.
@Suite("Court standing", .tags(.unit, .critical, .domain))
struct CourtStandingTests {
    // MARK: - The ladder

    @Test("The ladder has six ranks whose thresholds are 1, 5, 15, 30, 60 and 100")
    func ladderThresholds() {
        // When the ranks are listed in declaration order
        let thresholds = CourtRank.allCases.map(\.threshold)

        // Then they match the D194 ladder exactly
        #expect(thresholds == [1, 5, 15, 30, 60, 100])
    }

    @Test("Raw values are the position on the ladder, and ordering follows it")
    func ladderOrdering() {
        // When the ranks are read
        let ranks = CourtRank.allCases

        // Then raw values run 1...6 and sorting by `<` keeps declaration order
        #expect(ranks.map(\.rawValue) == [1, 2, 3, 4, 5, 6])
        #expect(ranks.sorted() == ranks)
        #expect(ranks.reversed().sorted() == ranks)
    }

    // MARK: - Rank

    @Test(
        "Rank is the highest threshold reached",
        arguments: [
            (1, 1), (4, 1), (5, 5), (14, 5), (15, 15), (29, 15),
            (30, 30), (59, 30), (60, 60), (99, 60), (100, 100), (1000, 100)
        ]
    )
    func rankForVerdictDays(verdictDays: Int, expectedThreshold: Int) throws {
        // When the rank is computed
        let rank = try #require(CourtStanding.rank(verdictDays: verdictDays))

        // Then it is the highest threshold at or below the day count
        #expect(rank.threshold == expectedThreshold)
    }

    @Test("No verdict days gives no rank", arguments: [0, -1, -100])
    func noRankBeforeTheFirstVerdict(verdictDays: Int) {
        // When the rank is computed for zero or a negative count
        let rank = CourtStanding.rank(verdictDays: verdictDays)

        // Then there is none
        #expect(rank == nil)
    }

    // MARK: - Next threshold

    @Test(
        "The next threshold is the first one above the count",
        arguments: [(0, 1), (1, 5), (4, 5), (5, 15), (14, 15), (15, 30), (59, 60), (60, 100), (99, 100)]
    )
    func nextThresholdAbove(verdictDays: Int, expected: Int) throws {
        // When the next threshold is read
        let next = try #require(CourtStanding.nextThreshold(after: verdictDays))

        // Then it is strictly above the count and the nearest one
        #expect(next == expected)
    }

    @Test("Nothing follows the last rank", arguments: [100, 101, 1000])
    func noThresholdAfterTheTop(verdictDays: Int) {
        // When the next threshold is read at or past 100
        let next = CourtStanding.nextThreshold(after: verdictDays)

        // Then the ladder is finished
        #expect(next == nil)
    }

    // MARK: - Case number

    @Test("The first, a middle and the last key take positions 1, 3 and the count")
    func caseNumberAtTheEdgesAndMiddle() throws {
        // Given five days, supplied unordered by virtue of being a Set
        let keys: Set = ["2026-09-14", "2026-09-12", "2026-09-10", "2026-09-13", "2026-09-11"]

        // When each position is read
        let first = try #require(CourtStanding.caseNumber(of: "2026-09-10", in: keys))
        let middle = try #require(CourtStanding.caseNumber(of: "2026-09-12", in: keys))
        let last = try #require(CourtStanding.caseNumber(of: "2026-09-14", in: keys))

        // Then they follow ascending date order
        #expect(first == 1)
        #expect(middle == 3)
        #expect(last == 5)
    }

    @Test("Gaps between days do not change the position, only the order")
    func caseNumberIgnoresGaps() throws {
        // Given days with holes of different sizes
        let keys: Set = ["2026-03-01", "2026-03-09", "2026-04-20", "2026-08-02"]

        // When each is numbered
        let numbers = try ["2026-03-01", "2026-03-09", "2026-04-20", "2026-08-02"].map {
            try #require(CourtStanding.caseNumber(of: $0, in: keys))
        }

        // Then they are 1...4 despite the distances
        #expect(numbers == [1, 2, 3, 4])
    }

    @Test("Ordering is by date across a month and a year boundary, not by insertion")
    func caseNumberAcrossYearBoundary() throws {
        // Given days around the new year inserted newest first
        let keys: Set = ["2027-01-02", "2027-01-01", "2026-12-31", "2026-12-30", "2026-11-30"]

        // When each is numbered, oldest to newest
        let ordered = ["2026-11-30", "2026-12-30", "2026-12-31", "2027-01-01", "2027-01-02"]
        let numbers = try ordered.map { try #require(CourtStanding.caseNumber(of: $0, in: keys)) }

        // Then the positions run 1...5 in date order
        #expect(numbers == [1, 2, 3, 4, 5])
    }

    @Test("A key outside the set has no case number")
    func caseNumberOfAbsentKey() {
        // Given three days
        let keys: Set = ["2026-09-10", "2026-09-11", "2026-09-13"]

        // When a day inside the span but not in the set is numbered
        let number = CourtStanding.caseNumber(of: "2026-09-12", in: keys)

        // Then it has none
        #expect(number == nil)
    }

    @Test("An empty set numbers nothing")
    func caseNumberInEmptySet() {
        // When any key is numbered against no days
        let number = CourtStanding.caseNumber(of: "2026-09-10", in: [])

        // Then there is none
        #expect(number == nil)
    }

    @Test("A day's number does not move when later days are added")
    func caseNumberIsStableWhenLaterDaysAreAdded() throws {
        // Given a day among three, then the same set grown by two later days
        let before: Set = ["2026-09-10", "2026-09-11", "2026-09-12"]
        let after = before.union(["2026-09-20", "2026-09-21"])

        // When the same day is numbered in both
        let numberBefore = try #require(CourtStanding.caseNumber(of: "2026-09-11", in: before))
        let numberAfter = try #require(CourtStanding.caseNumber(of: "2026-09-11", in: after))

        // Then it is unchanged
        #expect(numberBefore == 2)
        #expect(numberAfter == 2)
    }

    // MARK: - Milestone

    /// `count` consecutive keys `2026-10-01`, `2026-10-02`, ... — written as literals through a fixed format.
    private func keys(count: Int) -> [String] {
        (1 ... count).map { "2026-10-" + ($0 < 10 ? "0\($0)" : "\($0)") }
    }

    @Test("The day that reaches a threshold carries that rank")
    func milestoneOnTheExactThresholdDay() throws {
        // Given five days
        let days = keys(count: 5)

        // When the fifth-oldest day is read
        let rank = try #require(CourtStanding.milestone(of: days[4], in: Set(days)))

        // Then it is the threshold-5 milestone
        #expect(rank.threshold == 5)
    }

    @Test("The day before a threshold is not a milestone")
    func noMilestoneBeforeTheThreshold() {
        // Given five days
        let days = keys(count: 5)

        // When the fourth-oldest day is read
        let rank = CourtStanding.milestone(of: days[3], in: Set(days))

        // Then there is no stamp
        #expect(rank == nil)
    }

    @Test("Later days never move an earlier milestone, and the day after is not one")
    func milestoneIsStableWhenLaterDaysAreAdded() throws {
        // Given six days
        let days = keys(count: 6)

        // When the fifth and sixth are read
        let fifth = try #require(CourtStanding.milestone(of: days[4], in: Set(days)))
        let sixth = CourtStanding.milestone(of: days[5], in: Set(days))

        // Then the fifth is still the threshold-5 milestone and the sixth is none
        #expect(fifth.threshold == 5)
        #expect(sixth == nil)
    }

    @Test("A single day is the first milestone")
    func milestoneOfTheFirstDay() throws {
        // When the only day is read
        let rank = try #require(CourtStanding.milestone(of: "2026-10-01", in: ["2026-10-01"]))

        // Then it reaches threshold 1
        #expect(rank.threshold == 1)
    }

    @Test(
        "Every ladder threshold is a milestone on exactly its case number",
        arguments: [(1, 1), (5, 5), (15, 15), (30, 30), (60, 60), (100, 100)]
    )
    func milestoneAtEachThreshold(caseNumber: Int, expectedThreshold: Int) throws {
        // Given exactly as many consecutive days as the threshold, spanning months via day offsets
        let days = daysFromEpochStart(count: caseNumber)

        // When the newest day is read
        let newest = try #require(days.last)
        let rank = try #require(CourtStanding.milestone(of: newest, in: Set(days)))

        // Then it carries that threshold's rank
        #expect(rank.threshold == expectedThreshold)
    }

    @Test("A day that is not a threshold position is not a milestone", arguments: [2, 4, 6, 14, 16, 31, 99, 101])
    func noMilestoneBetweenThresholds(caseNumber: Int) throws {
        // Given exactly caseNumber consecutive days
        let days = daysFromEpochStart(count: caseNumber)

        // When the newest day is read
        let newest = try #require(days.last)

        // Then there is no stamp
        #expect(CourtStanding.milestone(of: newest, in: Set(days)) == nil)
    }

    @Test("An absent key is not a milestone")
    func milestoneOfAbsentKey() {
        // Given five days and a key outside them
        let days = keys(count: 5)

        // When the absent key is read
        let rank = CourtStanding.milestone(of: "2026-11-01", in: Set(days))

        // Then there is none
        #expect(rank == nil)
    }

    /// `count` consecutive `yyyy-MM-dd` keys starting 2026-01-01, built with a Gregorian UTC calendar.
    private func daysFromEpochStart(count: Int) -> [String] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let start = DateComponents(calendar: calendar, year: 2026, month: 1, day: 1).date ?? .distantPast
        return (0 ..< count).map { offset in
            let date = calendar.date(byAdding: .day, value: offset, to: start) ?? start
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            let year = parts.year ?? 0, month = parts.month ?? 0, day = parts.day ?? 0
            return "\(year)-" + (month < 10 ? "0\(month)" : "\(month)") + "-" + (day < 10 ? "0\(day)" : "\(day)")
        }
    }
}
