//
//  BribeTier+Reaction.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

extension BribeTier {
    /// What the judge says once bribed, in place of the jar's pitch (D165).
    ///
    /// Decoration in the flourish's voice: about the court, never about the person, and never a
    /// number — prices come only from StoreKit's own `ProductView`. `BribeCopyLocalizationTests`
    /// runs every line, in both languages, through `NarrationValidator`.
    var reaction: LocalizedStringResource {
        switch self {
        case .small:
            LocalizedStringResource(
                "The court noticed nothing. The court is also smiling.",
                comment: "Judge reaction on the verdict screen after the smallest bribe (D165)"
            )
        case .medium:
            LocalizedStringResource(
                "Most irregular. The gavel has been polished in your name.",
                comment: "Judge reaction on the verdict screen after the medium bribe (D165)"
            )
        case .large:
            LocalizedStringResource(
                "Scandalous! Court is adjourned for a celebratory snack.",
                comment: "Judge reaction on the verdict screen after the largest bribe (D165)"
            )
        }
    }
}
