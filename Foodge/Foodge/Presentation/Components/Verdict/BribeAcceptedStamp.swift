//
//  BribeAcceptedStamp.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import SwiftUI

/// "Bribe accepted", inked under the verdict of a day with a standing bribe (D165).
///
/// Decoration only: it sits beside the verdict and never changes it. Smaller than the category
/// stamp and tilted the other way, so it reads as a second stamp on the same case. Burgundy on
/// `appOnBurgundy` is a measured pair (`PaletteContrastTests`).
@MainActor
struct BribeAcceptedStamp: View {
    nonisolated static let text = LocalizedStringResource(
        "Bribe accepted",
        comment: "Stamp on the verdict and the filed case of a day with a standing bribe (D165)"
    )

    var body: some View {
        Label {
            Text(Self.text)
                .textCase(.uppercase)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "checkmark.seal.fill")
                .accessibilityHidden(true)
        }
        .font(.subheadline.weight(.heavy))
        .foregroundStyle(.appOnBurgundy)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.appBurgundy, in: .rect(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(.appOnBurgundy.opacity(0.6), lineWidth: 1.5)
                .padding(3)
        }
        .rotationEffect(.degrees(4))
        .accessibilityElement(children: .combine)
    }
}

#Preview(traits: .sampleData) {
    BribeAcceptedStamp()
        .padding()
        .background { StageBackground(accent: Color(DinnerCategory.treat.tint)) }
}
