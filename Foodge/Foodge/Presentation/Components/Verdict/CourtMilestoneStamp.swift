//
//  CourtMilestoneStamp.swift
//  Foodge
//
//  Created by ARC Labs Studio on 11/12/2026.
//

import SwiftUI

/// The rank reached on this day, inked on its verdict and its filed case (D195).
///
/// Decoration only: it counts days a verdict was asked for and never changes one. On a milestone
/// day the case number is the rank's threshold, so the rank alone is enough to draw it. Tilted the
/// other way from `BribeAcceptedStamp` so the two read as separate stamps on the same case.
/// `appOnBurgundy` on `appBurgundy` is a measured pair (`PaletteContrastTests`).
@MainActor
struct CourtMilestoneStamp: View {
    let rank: CourtRank

    var body: some View {
        Label {
            VStack(spacing: 2) {
                Text(rank.title)
                    .textCase(.uppercase)
                    .font(.subheadline.weight(.heavy))
                Text("Case No. \(rank.threshold)", comment: "Milestone stamp: the number of this day's case (D195)")
                    .font(.caption.weight(.semibold))
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "rosette")
                .accessibilityHidden(true)
        }
        .foregroundStyle(.appOnBurgundy)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.appBurgundy, in: .rect(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(.appOnBurgundy.opacity(0.6), lineWidth: 1.5)
                .padding(3)
        }
        .rotationEffect(.degrees(-3))
        .accessibilityElement(children: .combine)
    }
}

#Preview(traits: .sampleData) {
    CourtMilestoneStamp(rank: SampleStanding.milestone)
        .padding()
        .background { StageBackground(accent: Color(DinnerCategory.treat.tint)) }
}
