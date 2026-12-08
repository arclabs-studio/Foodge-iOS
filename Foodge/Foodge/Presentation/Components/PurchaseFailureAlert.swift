//
//  PurchaseFailureAlert.swift
//  Foodge
//
//  Created by ARC Labs Studio on 04/12/2026.
//

import SwiftUI

/// The alert shown when a purchase started from a StoreKit view fails (D189).
///
/// A screen that handles `onInAppPurchaseCompletion` replaces StoreKit's own error alert, so it
/// has to show one itself. The copy names the App Store and claims nothing about a charge — Foodge
/// cannot know. A cancel is not a failure and never reaches here.
@MainActor
struct PurchaseFailureAlert: ViewModifier {
    @Binding var isPresented: Bool

    nonisolated static let title = LocalizedStringResource(
        "Purchase not completed",
        comment: "Alert title when an in-app purchase fails (D189)"
    )
    nonisolated static let message = LocalizedStringResource(
        "The App Store couldn’t complete the purchase. Try again later.",
        comment: "Alert message when an in-app purchase fails; claims nothing about a charge (D189)"
    )

    func body(content: Content) -> some View {
        // No actions: the system supplies the single OK button and clears the binding.
        content.alert(Text(Self.title), isPresented: $isPresented) {} message: {
            Text(Self.message)
        }
    }
}

extension View {
    /// Shows ``PurchaseFailureAlert`` while `isPresented` is `true`.
    func purchaseFailureAlert(isPresented: Binding<Bool>) -> some View {
        modifier(PurchaseFailureAlert(isPresented: isPresented))
    }
}
