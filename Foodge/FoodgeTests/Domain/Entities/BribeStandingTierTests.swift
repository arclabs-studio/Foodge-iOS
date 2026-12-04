//
//  BribeStandingTierTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 03/12/2026.
//

@testable import Foodge
import Testing

/// Which bribe the judge honours on a given day: the biggest one bought that day.
@Suite("Bribe standing tier", .tags(.unit, .domain))
struct BribeStandingTierTests {
    private let day = "2026-11-20"
    private let otherDay = "2026-11-19"

    private func bribe(_ tier: BribeTier, on key: String) -> BribeRecord {
        BribeRecord(localDayKey: key, tier: tier)
    }

    @Test("Tiers order by declared size, not alphabetically")
    func tiersOrderBySize() {
        // Then — wrong implementation: Comparable via the String raw value, where "large" < "medium" < "small"
        #expect(BribeTier.small < .medium)
        #expect(BribeTier.medium < .large)
        #expect(BribeTier.small < .large)
        #expect(!(BribeTier.large < .small))
    }

    @Test("No bribes means no standing tier")
    func emptyHasNoTier() {
        // Given
        let bribes: [BribeRecord] = []

        // Then
        #expect(bribes.standingTier(on: day) == nil)
    }

    @Test("A bribe on another day does not count")
    func otherDayDoesNotCount() {
        // Given a large bribe bought yesterday — wrong implementation: ignores the day key
        let bribes = [bribe(.large, on: otherDay)]

        // Then
        #expect(bribes.standingTier(on: day) == nil)
    }

    @Test("A single bribe that day is the standing tier", arguments: BribeTier.allCases)
    func singleBribe(tier: BribeTier) {
        // Given
        let bribes = [bribe(tier, on: day)]

        // Then — wrong implementation: returns a fixed tier
        #expect(bribes.standingTier(on: day) == tier)
    }

    @Test("Several bribes that day give the biggest, whatever the order")
    func biggestWins() {
        // Given the same three bribes in each arrangement
        let arrangements: [[BribeTier]] = [
            [.large, .small, .medium],
            [.small, .medium, .large],
            [.medium, .large, .small],
            [.small, .large]
        ]

        for tiers in arrangements {
            let bribes = tiers.map { bribe($0, on: day) }

            // Then — wrong implementation: first or last record wins
            #expect(bribes.standingTier(on: day) == .large, "\(tiers)")
        }
    }

    @Test("A bigger bribe on another day does not outrank today's")
    func otherDaysBiggerBribeIsIgnored() {
        // Given a small bribe today and a large one yesterday
        let bribes = [bribe(.large, on: otherDay), bribe(.small, on: day)]

        // Then — wrong implementation: takes the maximum of all records
        #expect(bribes.standingTier(on: day) == .small)
    }
}
