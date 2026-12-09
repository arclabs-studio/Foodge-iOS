//
//  EvidenceSnapshot+LocalDayKey.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

extension EvidenceSnapshot {
    /// The local day this evidence was evaluated on, in its own time zone — so a case reopened after
    /// travel still files under the day it was decided in.
    ///
    /// Falls back to `.gmt` only if the stored identifier is somehow unparseable —
    /// documented-unreachable, same idiom as `SyntheticScenarios.date`.
    var localDayKey: String {
        LocalDayKey.key(for: evaluatedAt, in: TimeZone(identifier: timeZoneIdentifier) ?? .gmt)
    }
}
