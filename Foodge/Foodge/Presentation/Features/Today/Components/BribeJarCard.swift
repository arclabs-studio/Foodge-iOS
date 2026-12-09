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
/// One of three Presentation files that import StoreKit (D187, D189), this one for `ProductView`: name, price and
/// Buy come from the storefront, never from our copy. A finished purchase is turned into a
/// ``PurchaseOutcome`` here and handed to ``FoodgePlusViewModel``; a live run showed StoreKit views
/// do not reliably deliver to `Transaction.updates` (D189). The reaction then follows from the
/// view model.
@MainActor
struct BribeJarCard: View {
    /// The biggest bribe standing for this verdict's day, or `nil` for the pitch.
    let tier: BribeTier?
    @Bindable var foodgePlus: FoodgePlusViewModel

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
        .onInAppPurchaseCompletion { _, result in
            await foodgePlus.purchaseFinished(PurchaseOutcome(result))
        }
        .purchaseFailureAlert(isPresented: $foodgePlus.isShowingPurchaseFailure)
        // The reaction replaces the pitch in place, with no navigation, so VoiceOver would not
        // otherwise hear that the judge reacted (WCAG 4.1.3). Announces whenever the standing tier
        // changes to a non-nil value, not on the initial one.
        .onChange(of: tier) { _, newTier in
            guard let newTier else { return }
            AccessibilityNotification.Announcement(String(localized: newTier.reaction)).post()
        }
    }
}

#if DEBUG
    #Preview("Pitch", traits: .sampleData) {
        ScrollView {
            BribeJarCard(tier: nil, foodgePlus: PreviewDependencies.foodgePlus().makeFoodgePlusViewModel())
                .padding()
        }
        .background { StageBackground(accent: Color(DinnerCategory.balanced.tint)) }
    }

    #Preview("Reacted", traits: .sampleData) {
        ScrollView {
            BribeJarCard(tier: .large, foodgePlus: PreviewDependencies.foodgePlus().makeFoodgePlusViewModel())
                .padding()
        }
        .background { StageBackground(accent: Color(DinnerCategory.balanced.tint)) }
    }
#endif
