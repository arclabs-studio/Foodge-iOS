//
//  DocketStreakRow.swift
//  Foodge
//
//  Created by ARC Labs Studio on 09/12/2026.
//

import SwiftUI

/// How many days in a row the person has come before the judge (D192). Informs, never acts.
///
/// It counts verdicts requested, not food, and says nothing when the run breaks: the caller only
/// draws it for an owner with a run of 2 or more.
@MainActor
struct DocketStreakRow: View {
    let days: Int

    var body: some View {
        Text(
            "\(days) days in a row before the judge",
            comment: "History, Foodge+: consecutive days with a verdict; counts the ritual, never food (D192)"
        )
    }
}

#Preview(traits: .sizeThatFitsLayout, .sampleData) {
    List {
        Section {
            DocketStreakRow(days: 4)
        }
    }
}
