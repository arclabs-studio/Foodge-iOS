//
//  CourtStandingViewModel.swift
//  Foodge
//
//  Created by ARC Labs Studio on 11/12/2026.
//

import Foundation

/// Where the person stands before the judge, read from the saved cases (D194, D195).
///
/// Decoration only: it feeds the standing row, the milestone stamp and the judge's deck, and
/// reaches no rule, no dish and no entitlement. It reads every case, not the free window, and it
/// logs nothing — a count of days is derived from Health-backed data and would reveal how often
/// the app is used.
@MainActor
@Observable
final class CourtStandingViewModel {
    /// The local days that have a saved verdict.
    private var verdictDays: Set<String> = []

    @ObservationIgnored private let caseStore: any CaseStore

    init(caseStore: any CaseStore) {
        self.caseStore = caseStore
    }

    /// Days with a saved verdict; `0` before the first load.
    var count: Int {
        verdictDays.count
    }

    var rank: CourtRank? {
        CourtStanding.rank(verdictDays: count)
    }

    /// The count that reaches the next rank; `nil` at the top.
    var nextThreshold: Int? {
        CourtStanding.nextThreshold(after: count)
    }

    /// Reads every saved case and keeps the days that have a verdict — a case with no revision is
    /// not a verdict requested. A failed read keeps what was there: a rank or a stamp must not
    /// disappear because the store could not be read. Erasing local data rebuilds the tabs, and
    /// this view model with them, so that reset does not pass through here.
    func load() async {
        guard let cases = try? await caseStore.allCases() else { return }
        verdictDays = Set(cases.filter { $0.latestRevision != nil }.map(\.localDayKey))
    }

    /// The rank reached on `revision`'s day, or `nil` on any day that is not a milestone.
    func milestone(for revision: SavedRevision) -> CourtRank? {
        CourtStanding.milestone(of: revision.localDayKey, in: verdictDays)
    }
}
