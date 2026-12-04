//
//  SampleBribes.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

/// Standing bribes for previews, filed on the day the sample verdicts were decided — so the jar's
/// reaction, the stamp and the seal all have a case to land on.
enum SampleBribes {
    /// One bribe of `tier` on the day of `SyntheticScenarios.modestAllowance`, the day
    /// `SampleDecisions.savedRevision` and `PreviewDependencies.reopeningSavedCase` are filed under.
    static func onSampleDay(_ tier: BribeTier) -> [BribeRecord] {
        [BribeRecord(localDayKey: SyntheticScenarios.modestAllowance.snapshot.localDayKey, tier: tier)]
    }
}
