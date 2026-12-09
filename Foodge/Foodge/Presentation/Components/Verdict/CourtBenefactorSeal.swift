//
//  CourtBenefactorSeal.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import SwiftUI

/// "Court benefactor", a small seal on a History row and a filed case whose day has a standing
/// bribe (D165).
///
/// Sized like `CategoryBadgeView` so the two sit together on a row, in burgundy so it never reads
/// as a category. The name carries the meaning; the symbol is decorative.
@MainActor
struct CourtBenefactorSeal: View {
    nonisolated static let text = LocalizedStringResource(
        "Court benefactor",
        comment: "Seal on a History row and a filed case whose day has a standing bribe (D165)"
    )

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "seal.fill")
                .accessibilityHidden(true)
            Text(Self.text)
                .textCase(.uppercase)
                // A list row would otherwise measure it at one line and truncate it.
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.caption.weight(.heavy))
        .foregroundStyle(.appOnBurgundy)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        // A rounded rectangle, not a capsule: at accessibility sizes the name wraps to several lines,
        // and a capsule's round ends then cut through the first and last letters of each line.
        .background(.appBurgundy, in: .rect(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview(traits: .sampleData) {
    CourtBenefactorSeal()
        .padding()
}
