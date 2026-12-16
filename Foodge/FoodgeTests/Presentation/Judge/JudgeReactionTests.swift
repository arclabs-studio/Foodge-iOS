//
//  JudgeReactionTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 10/10/2026.
//

@testable import Foodge
import Foundation
import Testing

/// What the judge says when tapped (D146, WU-29-B; deck rule changed by D196), proven through the
/// component model the hero view reads: which quip is showing, and how many taps there have been.
///
/// D196 replaced the old oracle. The suite used to compare a fresh judge against
/// `JudgeQuip.allCases`; that stopped being the rule, because a judge now plays the quips its
/// person's rank has unlocked and a judge with no standing plays only the eight starter lines.
/// Using `allCases` as the oracle would now be wrong, and deriving the deck from
/// `JudgeQuip.deck(for:)` would let production grade itself. The oracle is therefore a **literal
/// array of the eight starter cases** (and, where a grown deck is needed, the two `.courtRegular`
/// lines written out) in this file. The properties the old suite proved are kept and re-expressed
/// against it: an untouched judge says nothing, the deck plays in order and wraps, no quip repeats
/// back to back, and `taps` moves by exactly one on every tap.
///
/// `taps` is not a statistic. It is the trigger the view hands to `keyframeAnimator(trigger:)` and
/// `sensoryFeedback(_:trigger:)`, so a tap that does not move it plays no hop and no haptic.
///
/// Not pinned: what a `setDeck` that is not a growth of the current deck does to the position.
@Suite("Judge reaction", .tags(.unit))
@MainActor
struct JudgeReactionTests {
    private let starters: [JudgeQuip] = [
        .orderInTheKitchen, .noBribes, .objectionOverruled, .allRise,
        .regulationWig, .silenceInCourt, .fridgeTakesTheStand, .courtAdjourned
    ]
    private let unlockedAtCourtRegular: [JudgeQuip] = [.usualSeat, .spatulaBailiff]
    private let unlockedLines: [JudgeQuip] = [
        .usualSeat, .spatulaBailiff, .filedUnderDelicious, .exhibitSpoon, .pantryLawyer, .cheeseJury,
        .pepperMillWitness, .sauceOnRecord, .approachTheBench, .courtColleague
    ]

    private func makeSUT() -> JudgeReaction {
        JudgeReaction()
    }

    /// Taps `count` times and returns the quips shown, in order.
    private func tapShown(_ sut: JudgeReaction, _ count: Int) throws -> [JudgeQuip] {
        try (1 ... count).map { tap in
            sut.tap()
            return try #require(sut.quip, "tap \(tap) showed no quip")
        }
    }

    // MARK: - Untouched

    @Test("A judge nobody has tapped has said nothing")
    func untouchedJudgeHasSaidNothing() {
        // Given a judge nobody has tapped
        let sut = makeSUT()

        // Then no quip is showing and the trigger has not moved
        #expect(sut.quip == nil, "an untouched judge is already showing \(String(describing: sut.quip))")
        #expect(sut.taps == 0)
    }

    @Test("Setting a deck shows no line and moves nothing")
    func settingADeckShowsNothing() {
        // Given a fresh judge
        let sut = makeSUT()

        // When a deck is set without a tap
        sut.setDeck([.usualSeat, .spatulaBailiff])

        // Then the bubble stays closed and the trigger has not moved. Catches a setDeck that
        // pre-selects a quip or counts as a tap.
        #expect(sut.quip == nil)
        #expect(sut.taps == 0)
    }

    // MARK: - Default (fail-closed) deck

    @Test("A judge with no standing walks exactly the eight starters and never an unlocked line")
    func freshJudgeWalksOnlyTheStarters() throws {
        // Given a fresh judge, which was never given a deck
        let sut = makeSUT()

        // When tapped through three full passes
        let shown = try tapShown(sut, 3 * starters.count)

        // Then it shows the literal starters in order, three times over. Catches a default deck
        // of `allCases` (shows lines 9...18), an empty default, and a shuffled one.
        #expect(shown == starters + starters + starters)
        let leaked = shown.filter { unlockedLines.contains($0) }
        #expect(leaked.isEmpty, "a judge with no standing showed locked lines \(leaked)")
    }

    // MARK: - Order, wrap, no repeat, taps

    @Test("Taps walk a deck from its first line in declared order and wrap")
    func tapsWalkTheDeckInDeclaredOrderAndWrap() throws {
        // Given a fresh judge handed a deck before any tap
        let sut = makeSUT()
        let deck: [JudgeQuip] = starters + unlockedAtCourtRegular
        sut.setDeck(deck)

        // When tapped through two full decks and one tap beyond
        let shown = try tapShown(sut, 2 * deck.count + 1)

        // Then tap n shows deck[(n - 1) % count]. Catches a walk that starts at the starter deck,
        // skips D[0], does not wrap, or is random.
        #expect(shown == deck + deck + [deck[0]])
    }

    @Test("A quip is never shown twice in a row", arguments: [8, 10])
    func aQuipIsNeverShownTwiceInARow(deckSize: Int) throws {
        // Given a fresh judge on a deck of the given size (starters, or starters plus two)
        let sut = makeSUT()
        sut.setDeck(Array((starters + unlockedAtCourtRegular).prefix(deckSize)))

        // When tapped through three full decks, crossing the wrap twice
        let shown = try tapShown(sut, 3 * deckSize)

        // Then no tap repeats its predecessor, including across the wrap
        for (index, quip) in shown.enumerated().dropFirst() {
            #expect(quip != shown[index - 1], "tap \(index + 1) showed \(quip) again")
        }
    }

    @Test("Every tap moves the trigger by exactly one, including the tap that wraps")
    func everyTapMovesTheTriggerByExactlyOne() {
        // Given a fresh judge on the starter deck
        let sut = makeSUT()
        let deckSize = starters.count

        // When tapped through two full decks and one tap beyond
        for tap in 1 ... (2 * deckSize + 1) {
            sut.tap()

            // Then the trigger equals the number of taps so far. A counter derived from the deck
            // position would reset at the wrap and the hop and haptic would stop playing.
            let isWrappingTap = tap > deckSize && (tap - 1) % deckSize == 0
            #expect(
                sut.taps == tap,
                "after tap \(tap)\(isWrappingTap ? " (the tap that wraps the deck)" : "") taps was \(sut.taps)"
            )
        }
    }

    // MARK: - Growing the deck mid-walk

    @Test("Growing the deck mid-walk continues the pass instead of replaying it", arguments: 1 ... 7)
    func growingTheDeckContinuesThePass(tapsBeforeGrowing k: Int) throws {
        // Given a judge that has heard k starter lines
        let sut = makeSUT()
        let heard = try tapShown(sut, k)
        #expect(heard == Array(starters.prefix(k)))

        // When the person's rank grows the deck to the court regular's
        sut.setDeck(JudgeQuip.deck(for: .courtRegular))
        #expect(sut.taps == k, "setDeck moved taps")
        #expect(sut.quip == starters[k - 1], "setDeck changed the line showing")

        // And the judge is tapped through the rest of the pass and one wrap
        let remaining = starters.count + unlockedAtCourtRegular.count - k
        let shown = try tapShown(sut, remaining + 1)

        // Then it continues starter[k]..., then the two unlocked lines, then wraps to starter[0].
        // Catches a grown deck that restarts at D[0] (replays heard lines) and one that skips
        // the new lines. Also no tap repeats the line before it, including the first after growing.
        #expect(shown == Array(starters.dropFirst(k)) + unlockedAtCourtRegular + [starters[0]])
        let sequence = heard + shown
        for (index, quip) in sequence.enumerated().dropFirst() {
            #expect(quip != sequence[index - 1], "tap \(index + 1) showed \(quip) twice in a row")
        }
    }

    @Test("taps still rises by exactly one per tap across a setDeck and wraps")
    func tapsRisesByOneAcrossASetDeck() {
        // Given a judge that has been tapped three times
        let sut = makeSUT()
        for _ in 1 ... 3 { sut.tap() }
        #expect(sut.taps == 3)

        // When the deck grows and the judge is tapped through two full grown decks
        sut.setDeck(JudgeQuip.deck(for: .courtRegular))
        for tap in 4 ... (3 + 2 * 10 + 1) {
            sut.tap()

            // Then the trigger is still the tap count. Catches a setDeck that resets taps, or one
            // that rebases it to the deck position.
            #expect(sut.taps == tap, "after tap \(tap) taps was \(sut.taps)")
        }
    }

    // MARK: - A deck that is not the old one grown

    @Test("A new deck that would replay the line on screen skips to the one after it")
    func aReorderedDeckDoesNotRepeatTheLineShowing() throws {
        // Given a judge on a two-line deck that has just shown its first line
        let sut = makeSUT()
        sut.setDeck([.orderInTheKitchen, .noBribes])
        let first = try #require(tapShown(sut, 1).first)
        try #require(first == .orderInTheKitchen)

        // When it is handed the same two lines the other way round, so the next position in the
        // walk now holds the line already on screen
        sut.setDeck([.noBribes, .orderInTheKitchen])
        let next = try #require(tapShown(sut, 1).first)

        // Then the tap shows the other line and still counts once. Catches a walk that reads the
        // next position without looking at what is showing — the only test here that fails when
        // the repeat guard in `tap()` is removed, because a grown deck never needs it.
        #expect(next == .noBribes, "the tap after the new deck showed \(next) again")
        #expect(sut.taps == 2)
    }

    // MARK: - Empty deck

    @Test("An empty deck on a fresh judge is ignored and the starters keep playing")
    func emptyDeckOnFreshJudgeIsIgnored() throws {
        // Given a fresh judge told to play nothing
        let sut = makeSUT()
        sut.setDeck([])

        // When tapped through a full pass and one more
        let shown = try tapShown(sut, starters.count + 1)

        // Then nothing crashed or stalled and the starters play. Catches an adopted empty deck
        // (a modulo by zero trap) and a reset of the deck to allCases.
        #expect(shown == starters + [starters[0]])
    }

    @Test("An empty deck mid-walk leaves the walk exactly as it was")
    func emptyDeckMidWalkChangesNothing() throws {
        // Given a judge that has heard three starter lines
        let sut = makeSUT()
        _ = try tapShown(sut, 3)

        // When it is handed an empty deck
        sut.setDeck([])

        // Then quip and taps are untouched, and the walk continues with starter[3]. Catches a
        // setDeck([]) that restarts the walk or clears the deck.
        #expect(sut.taps == 3)
        #expect(sut.quip == starters[2])
        let shown = try tapShown(sut, 6)
        #expect(shown == Array(starters.dropFirst(3)) + [starters[0]])
    }

    @Test("An empty deck keeps a grown deck rather than falling back to the starters")
    func emptyDeckKeepsTheGrownDeck() throws {
        // Given a fresh judge on the court regular's ten-line deck
        let sut = makeSUT()
        sut.setDeck(JudgeQuip.deck(for: .courtRegular))

        // When an empty deck is set and the judge is tapped through one full grown pass
        sut.setDeck([])
        let shown = try tapShown(sut, 10)

        // Then all ten lines play, unlocked ones included. Catches an empty array that resets to
        // the starters.
        #expect(shown == starters + unlockedAtCourtRegular)
    }
}
