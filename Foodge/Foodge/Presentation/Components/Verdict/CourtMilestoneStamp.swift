//
//  CourtMilestoneStamp.swift
//  Foodge
//
//  Created by ARC Labs Studio on 11/12/2026.
//

import SwiftUI

/// The rank reached on this day, inked on its verdict and its filed case (D195).
///
/// Informs, never acts: it is one VoiceOver element labelled `CourtRank.milestoneLabel`, and it counts
/// days a verdict was asked for without ever changing one. On a milestone
/// day the case number is the rank's threshold, so the rank alone is enough to draw it. Tilted the
/// other way from `BribeAcceptedStamp` so the two read as separate stamps on the same case.
/// `appOnBurgundy` on `appBurgundy` is a measured pair (`PaletteContrastTests`).
@MainActor
struct CourtMilestoneStamp: View {
    let rank: CourtRank

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // At accessibility sizes the rosette stacks above the text so the title gets the stamp's whole
        // width; beside it, the longest Spanish title breaks mid-word ("SECRETA-RÍA").
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            Image(systemName: "rosette")
                .accessibilityHidden(true)
            VStack(spacing: 2) {
                Text(rank.title)
                    .textCase(.uppercase)
                    .font(.subheadline.weight(.heavy))
                Text("Case No. \(rank.threshold)", comment: "Milestone stamp: the number of this day's case (D195)")
                    .font(.caption.weight(.semibold))
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(rank.milestoneLabel))
    }
}

#Preview(traits: .sampleData) {
    CourtMilestoneStamp(rank: SampleStanding.milestone)
        .padding()
        .background { StageBackground(accent: Color(DinnerCategory.treat.tint)) }
}
