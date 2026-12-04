//
//  BribeCopyLocalizationTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 03/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// The bribe jar's copy is decoration with the flourish's voice rules, proven the way the judge's
/// quips are (see `JudgeQuipLocalizationTests`): the validator is the oracle for "obeys the voice
/// rules", the built `es.lproj` is the oracle for "has a Spanish line", and the English source is
/// read from `LocalizedStringResource.key`, never resolved through the running locale.
///
/// Titles, the stamp and the seal are fragments without a terminal stop. The validator imposes no
/// sentence shape beyond "no newline, at most two terminators, at most 160 characters", so they
/// are held to the same rules as the sentences rather than exempted.
@MainActor
@Suite("Bribe copy localization", .tags(.integration, .critical))
struct BribeCopyLocalizationTests {
    /// Every line the bribe jar adds. An enum, so the arguments carry no isolated resource.
    enum Line: CaseIterable {
        case smallReaction, mediumReaction, largeReaction
        case title, pitch, footer, stamp, seal

        var resource: LocalizedStringResource {
            switch self {
            case .smallReaction: BribeTier.small.reaction
            case .mediumReaction: BribeTier.medium.reaction
            case .largeReaction: BribeTier.large.reaction
            case .title: BribeJarCard.title
            case .pitch: BribeJarCard.pitch
            case .footer: BribeJarCard.footer
            case .stamp: BribeAcceptedStamp.text
            case .seal: CourtBenefactorSeal.text
            }
        }
    }

    private static let spanishStrings: [String: String] = {
        guard
            let lprojURL = Bundle.main.url(forResource: "es", withExtension: "lproj"),
            let dictionary = NSDictionary(
                contentsOf: lprojURL.appendingPathComponent("Localizable.strings")
            ) as? [String: String]
        else {
            return [:]
        }
        return dictionary
    }()

    private static func english(of line: Line) -> String {
        line.resource.key
    }

    private static func spanish(of line: Line) throws -> String {
        try #require(
            spanishStrings[english(of: line)],
            "\(line) ships no Spanish line: \"\(english(of: line))\" is absent from es.lproj"
        )
    }

    private static func sharedLines(_ lines: [(line: Line, text: String)]) -> [String] {
        Dictionary(grouping: lines, by: \.text)
            .filter { $0.value.count > 1 }
            .map { text, owners in
                "\(owners.map { "\($0.line)" }.sorted().joined(separator: ", ")) share \"\(text)\""
            }
            .sorted()
    }

    // MARK: - English

    @Test("The English copy is exactly what the design specifies")
    func englishCopyIsTheAgreedText() {
        // Then — oracle: the literal lines agreed for WU-30-C. Wrong implementation: a reworded
        // line that still passes the validator, or the wrong line on the wrong tier
        #expect(Self.english(of: .smallReaction) == "The court noticed nothing. The court is also smiling.")
        #expect(Self.english(of: .mediumReaction) == "Most irregular. The gavel has been polished in your name.")
        #expect(Self.english(of: .largeReaction) == "Scandalous! Court is adjourned for a celebratory snack.")
        #expect(Self.english(of: .title) == "Bribe the judge")
        #expect(Self.english(of: .pitch) == "The verdict is final. The judge\u{2019}s mood is negotiable.")
        #expect(Self.english(of: .footer)
            == "A bribe never changes the verdict or the dish. The judge just smiles more.")
        #expect(Self.english(of: .stamp) == "Bribe accepted")
        #expect(Self.english(of: .seal) == "Court benefactor")
    }

    @Test("Every English bribe line satisfies the narration voice rules", arguments: Line.allCases)
    func englishLinesPassTheValidator(line: Line) {
        // Given the line's English source
        let english = Self.english(of: line)

        // Then — `.accepted` carries the normalized text, so equality also proves no stray whitespace
        #expect(
            NarrationValidator.validate(english) == .accepted(english),
            "The English \(line) line does not satisfy the narration voice rules: \"\(english)\""
        )
    }

    @Test("The English bribe lines are distinct")
    func englishLinesAreDistinct() {
        // Given
        let lines = Line.allCases.map { (line: $0, text: Self.english(of: $0)) }

        // Then — wrong implementation: one line reused for several tiers
        let shared = Self.sharedLines(lines)
        #expect(shared.isEmpty, "English bribe lines repeat each other: \(shared)")
    }

    // MARK: - Spanish

    @Test("Every bribe line ships a Spanish line that is not its English source", arguments: Line.allCases)
    func everyLineShipsASpanishLine(line: Line) throws {
        // Given the Spanish strings actually built into the app bundle
        try #require(
            !Self.spanishStrings.isEmpty,
            "es.lproj/Localizable.strings could not be read from the built app"
        )

        // Then it has a counterpart that is a translation, not the English copied across
        let spanish = try Self.spanish(of: line)
        #expect(
            spanish != Self.english(of: line),
            "The Spanish \(line) line is the English source copied across: \"\(spanish)\""
        )
    }

    @Test("The Spanish bribe lines are distinct")
    func spanishLinesAreDistinct() throws {
        // Given every shipped Spanish line — a missing one fails here by name
        let lines = try Line.allCases.map { try (line: $0, text: Self.spanish(of: $0)) }

        // Then
        let shared = Self.sharedLines(lines)
        #expect(shared.isEmpty, "Spanish bribe lines repeat each other: \(shared)")
    }

    @Test("Every Spanish bribe line satisfies the narration voice rules", arguments: Line.allCases)
    func spanishLinesPassTheValidator(line: Line) throws {
        // Given the shipped Spanish line
        let spanish = try Self.spanish(of: line)

        // Then it obeys the same rules — catching a natural translation that collides with the
        // Spanish banned list or number words (for example "mil", "hora", "dieta")
        #expect(
            NarrationValidator.validate(spanish) == .accepted(spanish),
            "The Spanish \(line) line does not satisfy the narration voice rules: \"\(spanish)\""
        )
    }
}
