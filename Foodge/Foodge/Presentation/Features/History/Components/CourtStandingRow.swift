//
//  CourtStandingRow.swift
//  Foodge
//
//  Created by ARC Labs Studio on 11/12/2026.
//

import SwiftUI

/// Where the person stands before the judge: the rank, the days with a verdict, and how far the
/// next rank is (D194). Informs, never acts.
///
/// It counts verdicts requested, not food, on every tier, and a missed day does not lower it — so
/// there is nothing here to say when one is. At the top rank there is no next threshold and no bar.
@MainActor
struct CourtStandingRow: View {
    let rank: CourtRank
    let count: Int
    let nextThreshold: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(rank.title)
                .font(.headline)
            LabeledContent {
                Text(count, format: .number)
            } label: {
                Text("Cases before the judge", comment: "History: days with a saved verdict; counts the ritual (D194)")
            }
            if let nextThreshold {
                ProgressView(value: Double(count), total: Double(nextThreshold)) {
                    Text(
                        "Next rank at case \(nextThreshold)",
                        comment: "History: the number of cases that reaches the next court rank (D194)"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.appBurgundyMuted)
                }
                // Without it VoiceOver reads the bar as a bare percentage.
                .accessibilityValue(
                    Text(
                        "\(count) of \(nextThreshold) cases",
                        comment: "VoiceOver value of the progress bar to the next court rank (D194)"
                    )
                )
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

#Preview(traits: .sizeThatFitsLayout, .sampleData) {
    List {
        Section {
            CourtStandingRow(
                rank: SampleStanding.climbing.rank,
                count: SampleStanding.climbing.count,
                nextThreshold: SampleStanding.climbing.nextThreshold
            )
        }
    }
}

#Preview("Top rank", traits: .sizeThatFitsLayout, .sampleData) {
    List {
        Section {
            CourtStandingRow(
                rank: SampleStanding.top.rank,
                count: SampleStanding.top.count,
                nextThreshold: SampleStanding.top.nextThreshold
            )
        }
    }
}
