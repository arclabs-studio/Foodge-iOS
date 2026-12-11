//
//  JudgeQuipDeckTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 11/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// Which judge quips each court rank unlocks (D196), proven against literals written out in this
/// file: the eight starter lines, the table of two lines per rank, and the cumulative deck each
/// rank plays. No expectation here is computed from `unlockRank` or `deck(for:)` themselves, so an
/// implementation cannot agree with its own mistake.
///
/// Reordering or renaming a case is deliberately a failure: the declared order is the order the
/// deck plays in, and the table below is the approved unlock schedule.
@Suite("Judge quip decks", .tags(.unit))
struct JudgeQuipDeckTests {
    private let starters: [JudgeQuip] = [
        .orderInTheKitchen, .noBribes, .objectionOverruled, .allRise,
        .regulationWig, .silenceInCourt, .fridgeTakesTheStand, .courtAdjourned
    ]

    // MARK: - unlockRank

    @Test("Each starter line is available to everyone", arguments: [
        JudgeQuip.orderInTheKitchen, .noBribes, .objectionOverruled, .allRise,
        .regulationWig, .silenceInCourt, .fridgeTakesTheStand, .courtAdjourned
    ])
    func starterLinesHaveNoUnlockRank(quip: JudgeQuip) {
        // Given a starter line
        // Then it has no unlock rank. Catches a starter accidentally gated behind a rank.
        #expect(quip.unlockRank == nil, "\(quip) is a starter line but unlocks at \(String(describing: quip.unlockRank))")
    }

    @Test("Each unlockable line unlocks at its approved rank", arguments: [
        (JudgeQuip.usualSeat, CourtRank.courtRegular),
        (.spatulaBailiff, .courtRegular),
        (.filedUnderDelicious, .kitchenClerk),
        (.exhibitSpoon, .kitchenClerk),
        (.pantryLawyer, .pantryBailiff),
        (.cheeseJury, .pantryBailiff),
        (.pepperMillWitness, .tableCounsel),
        (.sauceOnRecord, .tableCounsel),
        (.approachTheBench, .honoraryJudge),
        (.courtColleague, .honoraryJudge)
    ])
    func unlockableLinesUnlockAtTheirRank(quip: JudgeQuip, rank: CourtRank) throws {
        // Given a line from the unlock table
        // Then its rank is the table's. Catches a swapped, shifted or nil rank (a nil would leak
        // the line to a judge with no standing).
        let actual = try #require(quip.unlockRank, "\(quip) has no unlock rank but should unlock at \(rank)")
        #expect(actual == rank, "\(quip) unlocks at \(actual), the table says \(rank)")
    }

    @Test("Exactly the eight starters are rank-free and exactly the other ten are gated")
    func partitionIsEightAndTen() {
        // Given every declared quip
        let gated = JudgeQuip.allCases.filter { $0.unlockRank != nil }
        let free = JudgeQuip.allCases.filter { $0.unlockRank == nil }

        // Then the free ones are the literal starters and nothing else. Catches a new quip added
        // without a rank, or a starter dropped from the free set.
        #expect(free == starters, "rank-free quips were \(free)")
        #expect(gated.count == 10, "\(gated.count) quips are gated, expected 10")
        #expect(JudgeQuip.allCases.count == 18)
    }

    // MARK: - deck(for:)

    /// The lines each rank adds on top of the starters, cumulative and written out. Typed and held
    /// apart from the `@Test` attribute because the compiler could not type-check the same table
    /// inline in reasonable time.
    private static let unlockedUpTo: [(rank: CourtRank?, unlocked: [JudgeQuip])] = [
        (nil, []),
        (.firstHearing, []),
        (.courtRegular, [.usualSeat, .spatulaBailiff]),
        (.kitchenClerk, [.usualSeat, .spatulaBailiff, .filedUnderDelicious, .exhibitSpoon]),
        (
            .pantryBailiff,
            [.usualSeat, .spatulaBailiff, .filedUnderDelicious, .exhibitSpoon, .pantryLawyer, .cheeseJury]
        ),
        (
            .tableCounsel,
            [
                .usualSeat, .spatulaBailiff, .filedUnderDelicious, .exhibitSpoon, .pantryLawyer, .cheeseJury,
                .pepperMillWitness, .sauceOnRecord
            ]
        ),
        (
            .honoraryJudge,
            [
                .usualSeat, .spatulaBailiff, .filedUnderDelicious, .exhibitSpoon, .pantryLawyer, .cheeseJury,
                .pepperMillWitness, .sauceOnRecord, .approachTheBench, .courtColleague
            ]
        )
    ]

    @Test(
        "A rank plays the starters plus every line unlocked up to it, in declared order",
        arguments: unlockedUpTo.map { ($0.rank, JudgeQuip.starterLiteral + $0.unlocked) }
    )
    func deckForRankIsCumulative(rank: CourtRank?, expected: [JudgeQuip]) {
        // When asking for the deck of a rank (or of no standing)
        let deck = JudgeQuip.deck(for: rank)

        // Then it is the literal cumulative deck. Catches an off-by-one rank (< instead of <=),
        // a deck that ignores rank, one that returns only the newest pair, and a reordered deck.
        #expect(deck == expected, "deck for \(String(describing: rank)) was \(deck)")
    }

    @Test("The top rank plays every quip, so none is orphaned")
    func topRankReachesEveryQuip() {
        // When asking for the honorary judge's deck
        let deck = JudgeQuip.deck(for: .honoraryJudge)

        // Then it is all 18 cases in declared order. Catches a case added with a rank no rank reaches.
        #expect(deck == JudgeQuip.allCases)
        #expect(deck.count == 18)
    }
}

private extension JudgeQuip {
    /// The eight starter lines, written out rather than derived.
    static let starterLiteral: [JudgeQuip] = [
        .orderInTheKitchen, .noBribes, .objectionOverruled, .allRise,
        .regulationWig, .silenceInCourt, .fridgeTakesTheStand, .courtAdjourned
    ]
}
