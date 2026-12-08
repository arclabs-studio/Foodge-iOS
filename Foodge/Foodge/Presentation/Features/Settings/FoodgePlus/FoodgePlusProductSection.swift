//
//  FoodgePlusProductSection.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import StoreKit
import SwiftUI

/// The product itself: name, price and Buy all come from StoreKit's `ProductView`, never from our
/// copy, so the price is the storefront's own.
///
/// A finished purchase is turned into a ``PurchaseOutcome`` here and handed to
/// ``FoodgePlusViewModel``, which has the entitlement service finish it and re-read what is owned.
/// A live run showed StoreKit views do not reliably deliver to `Transaction.updates` (D189). The
/// failure alert sits on ``FoodgePlusSheet``, not on this `Section`, so it is attached once.
@MainActor
struct FoodgePlusProductSection: View {
    let vm: FoodgePlusViewModel

    var body: some View {
        Section {
            ProductView(id: StoreProductID.plus)
        } footer: {
            Text(
                "A one-time purchase. Foodge+ reads nothing more from Apple Health and never changes how the category is decided.",
                comment: "Foodge+ disclosure under the product. A one-time purchase, not a subscription (D153, D181)"
            )
                .formCaption()
        }
        .onInAppPurchaseCompletion { _, result in
            await vm.purchaseFinished(PurchaseOutcome(result))
        }
    }
}

#if DEBUG
    #Preview(traits: .sizeThatFitsLayout, .sampleData) {
        Form {
            FoodgePlusProductSection(vm: PreviewDependencies.foodgePlus().makeFoodgePlusViewModel())
        }
    }
#endif
