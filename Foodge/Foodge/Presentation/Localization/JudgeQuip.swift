//
//  JudgeQuip.swift
//  Foodge
//
//  Created by ARC Labs Studio on 10/10/2026.
//

import Foundation

/// What the judge says when tapped (D146), and the lines a court rank unlocks (D196).
///
/// Decoration, written to the flourish's voice: about the case and the court, never about a
/// person's body, discipline or worth, and never telling anyone what to eat. That part is editorial.
/// The machine-checkable part — no number or unit, none of the banned phrases, one or two short
/// sentences — is enforced: `JudgeQuipLocalizationTests` runs every line, in both languages,
/// through `NarrationValidator`, the same check the model's flourish has to pass.
///
/// The declared order is the order a deck plays in. The first eight are the starter lines everyone
/// hears; the rest follow in rank order, so the starter lines are the start of every deck.
enum JudgeQuip: CaseIterable {
    case orderInTheKitchen
    case noBribes
    case objectionOverruled
    case allRise
    case regulationWig
    case silenceInCourt
    case fridgeTakesTheStand
    case courtAdjourned
    case usualSeat
    case spatulaBailiff
    case filedUnderDelicious
    case exhibitSpoon
    case pantryLawyer
    case cheeseJury
    case pepperMillWitness
    case sauceOnRecord
    case approachTheBench
    case courtColleague

    /// The rank that unlocks this line; `nil` for a starter line.
    var unlockRank: CourtRank? {
        switch self {
        case .orderInTheKitchen, .noBribes, .objectionOverruled, .allRise, .regulationWig, .silenceInCourt,
             .fridgeTakesTheStand, .courtAdjourned:
            nil
        case .usualSeat, .spatulaBailiff: .courtRegular
        case .filedUnderDelicious, .exhibitSpoon: .kitchenClerk
        case .pantryLawyer, .cheeseJury: .pantryBailiff
        case .pepperMillWitness, .sauceOnRecord: .tableCounsel
        case .approachTheBench, .courtColleague: .honoraryJudge
        }
    }

    /// The lines a judge plays for a person at `rank`, in declared order: the starter lines, plus
    /// every line a rank up to theirs unlocks. No rank means the starter lines only.
    static func deck(for rank: CourtRank?) -> [JudgeQuip] {
        allCases.filter { quip in
            guard let unlockRank = quip.unlockRank else { return true }
            guard let rank else { return false }
            return unlockRank <= rank
        }
    }

    var text: LocalizedStringResource {
        switch self {
        case .orderInTheKitchen:
            LocalizedStringResource("Order in the kitchen!", comment: "Judge quip when the judge is tapped")
        case .noBribes:
            LocalizedStringResource(
                "The court does not accept bribes. Unless it’s garlic bread.",
                comment: "Judge quip when the judge is tapped"
            )
        case .objectionOverruled:
            LocalizedStringResource("Objection noted. And overruled.", comment: "Judge quip when the judge is tapped")
        case .allRise:
            LocalizedStringResource(
                "All rise! The gavel has been polished for the occasion.",
                comment: "Judge quip when the judge is tapped"
            )
        case .regulationWig:
            LocalizedStringResource(
                "This wig is regulation. Do not ask about the wig.",
                comment: "Judge quip when the judge is tapped"
            )
        case .silenceInCourt:
            LocalizedStringResource(
                "Silence in court! The oven is deliberating.",
                comment: "Judge quip when the judge is tapped"
            )
        case .fridgeTakesTheStand:
            LocalizedStringResource(
                "The fridge will now take the stand.",
                comment: "Judge quip when the judge is tapped"
            )
        case .courtAdjourned:
            LocalizedStringResource(
                "Court is adjourned until someone mentions pizza.",
                comment: "Judge quip when the judge is tapped"
            )
        case .usualSeat:
            LocalizedStringResource(
                "The court has saved your usual seat.",
                comment: "Judge quip unlocked at the Court Regular rank (D196)"
            )
        case .spatulaBailiff:
            LocalizedStringResource(
                "The bailiff knows the way by now. The bailiff is a spatula.",
                comment: "Judge quip unlocked at the Court Regular rank (D196)"
            )
        case .filedUnderDelicious:
            LocalizedStringResource(
                "The clerk has filed the paperwork under delicious.",
                comment: "Judge quip unlocked at the Clerk of the Kitchen rank (D196)"
            )
        case .exhibitSpoon:
            LocalizedStringResource(
                "Exhibit A is a wooden spoon. It has seen things.",
                comment: "Judge quip unlocked at the Clerk of the Kitchen rank (D196)"
            )
        case .pantryLawyer:
            LocalizedStringResource(
                "The pantry requests a lawyer.",
                comment: "Judge quip unlocked at the Bailiff of the Pantry rank (D196)"
            )
        case .cheeseJury:
            LocalizedStringResource(
                "The jury is out. The jury is mostly cheese.",
                comment: "Judge quip unlocked at the Bailiff of the Pantry rank (D196)"
            )
        case .pepperMillWitness:
            LocalizedStringResource(
                "The court recognises the pepper mill as an expert witness.",
                comment: "Judge quip unlocked at the Counsel at the Table rank (D196)"
            )
        case .sauceOnRecord:
            LocalizedStringResource(
                "Let the record show the sauce was not rushed.",
                comment: "Judge quip unlocked at the Counsel at the Table rank (D196)"
            )
        case .approachTheBench:
            LocalizedStringResource(
                "Approach the bench. Mind the gravy.",
                comment: "Judge quip unlocked at the Honorary Judge rank (D196)"
            )
        case .courtColleague:
            LocalizedStringResource(
                "The court considers you a colleague. The wig is still not up for discussion.",
                comment: "Judge quip unlocked at the Honorary Judge rank (D196)"
            )
        }
    }
}
