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
/// No `onInAppPurchaseCompletion` handler: without one, a completed purchase arrives through
/// `Transaction.updates`, where `StoreKitEntitlementService` finishes it and broadcasts, and the
/// Foodge+ view model picks it up from there.
@MainActor
struct FoodgePlusProductSection: View {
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
    }
}

#Preview(traits: .sizeThatFitsLayout, .sampleData) {
    Form {
        FoodgePlusProductSection()
    }
}
