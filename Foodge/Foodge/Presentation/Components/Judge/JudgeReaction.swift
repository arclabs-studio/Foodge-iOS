//
//  JudgeReaction.swift
//  Foodge
//
//  Created by ARC Labs Studio on 10/10/2026.
//

import Observation

/// What the tappable judge is doing: which quip it is showing, and how many times it has been
/// tapped (D146).
///
/// A component model rather than a screen's view model, because it belongs to the judge wherever
/// the judge appears. It reaches nothing — no rule, no dish, no store — so tapping the judge can
/// never change a verdict. The deck plays in order and wraps, and while it holds two lines or more
/// a tap never shows the line the previous tap showed. A judge plays the starter lines until a screen hands it a larger deck
/// (D196), so a screen that sets nothing cannot show a line the person has not unlocked.
@Observable
@MainActor
final class JudgeReaction {
    /// The line in the speech bubble; `nil` until the judge is first tapped.
    private(set) var quip: JudgeQuip?

    /// Every tap, counted. The judge's hop and haptic are triggered by this changing, so it moves
    /// on every tap — including the one that wraps the deck back to its first line.
    private(set) var taps = 0

    private var deck = JudgeQuip.deck(for: nil)

    /// Where the next tap reads from. Kept apart from `taps` so a deck that grows mid-pass carries
    /// on from the same place: the starter lines open every deck, so the lines already heard stay
    /// behind it.
    private var position = 0

    /// Replaces the lines the judge plays. Shows nothing and counts nothing by itself; an empty
    /// deck is ignored, because a judge with nothing to say would break on the next tap.
    func setDeck(_ newDeck: [JudgeQuip]) {
        guard !newDeck.isEmpty else { return }
        deck = newDeck
    }

    /// Shows the next quip and counts the tap. Returns the quip now showing, for the announcement.
    @discardableResult
    func tap() -> JudgeQuip {
        var index = position % deck.count
        if deck[index] == quip, deck.count > 1 {
            index = (index + 1) % deck.count
        }
        let next = deck[index]
        quip = next
        position = index + 1
        taps += 1
        return next
    }
}
