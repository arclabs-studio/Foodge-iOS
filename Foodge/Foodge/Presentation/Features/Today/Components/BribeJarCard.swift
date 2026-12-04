//
//  BribeJarCard.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Accessibility
import StoreKit
import SwiftUI

/// The bribe jar under a saved verdict: the judge's pitch — or, once bribed, the reaction to the
/// biggest bribe of the day — the three bribes, and the promise that none of it changes the case
/// (D157, D165).
///
/// The second Presentation file that imports StoreKit, for `ProductView` only (D187): name, price
/// and Buy come from the storefront, never from our copy. No purchase handler — a completed bribe
/// arrives through `Transaction.updates`, and the reaction follows from `FoodgePlusViewModel`.
@MainActor
struct BribeJarCard: View {
    /// The biggest bribe standing for this verdict's day, or `nil` for the pitch.
    let tier: BribeTier?

    nonisolated static let title = LocalizedStringResource(
        "Bribe the judge",
        comment: "Title of the bribe jar card on the verdict screen (D165)"
    )
    nonisolated static let pitch = LocalizedStringResource(
        "The verdict is final. The judge’s mood is negotiable.",
        comment: "Bribe jar pitch, shown until a bribe stands for the day (D165)"
    )
    nonisolated static let footer = LocalizedStringResource(
        "A bribe never changes the verdict or the dish. The judge just smiles more.",
        comment: "Bribe jar disclosure under the products: the reward is cosmetic (D157)"
    )

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                Text(tier?.reaction ?? Self.pitch)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(BribeTier.allCases, id: \.self) { offered in
                    ProductView(id: StoreProductID.productID(for: offered))
                        .productViewStyle(.compact)
                }

                Text(Self.footer)
                    .font(.footnote)
                    // `appBurgundyMuted` is measured on the stage card (`PaletteContrastTests`).
                    .foregroundStyle(.appBurgundyMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } label: {
            Text(Self.title)
        }
        .groupBoxStyle(.stageCard)
        // The reaction replaces the pitch in place, with no navigation, so VoiceOver would not
        // otherwise hear that the judge reacted (WCAG 4.1.3). Not on the initial value: a day
        // already bribed is read with the card.
        .onChange(of: tier) { _, newTier in
            guard let newTier else { return }
            AccessibilityNotification.Announcement(String(localized: newTier.reaction)).post()
        }
    }
}

#Preview("Pitch", traits: .sampleData) {
    ScrollView {
        BribeJarCard(tier: nil)
            .padding()
    }
    .background { StageBackground(accent: Color(DinnerCategory.balanced.tint)) }
}

#Preview("Reacted", traits: .sampleData) {
    ScrollView {
        BribeJarCard(tier: .large)
            .padding()
    }
    .background { StageBackground(accent: Color(DinnerCategory.balanced.tint)) }
}
