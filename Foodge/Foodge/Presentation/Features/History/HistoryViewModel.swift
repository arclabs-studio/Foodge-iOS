//
//  HistoryViewModel.swift
//  Foodge
//
//  Created by ARC Labs Studio on 23/09/2026.
//

import Foundation
import OSLog

/// Drives the History tab: every case Foodge has ruled on, most recent first — or, on the free
/// tier, the last seven local days of them (D155, D193).
///
/// `load()` never guards on the current stage — unlike `TodayViewModel.onAppear()`'s
/// `guard case .gathering …` — because every tab revisit must re-fetch: History exists purely to
/// reflect whatever Today most recently saved.
@MainActor
@Observable
final class HistoryViewModel {
    /// Where the list currently stands.
    enum Stage: Sendable {
        case loading
        case loaded([SavedCase])
        case error(FoodgeError)

        /// A bare state label, safe to log. Not even the number of cases: a count is derived
        /// from Health-backed data and would reveal usage cadence in a sysdiagnose.
        var logLabel: String {
            switch self {
            case .loading: "loading"
            case .loaded: "loaded"
            case .error: "error"
            }
        }
    }

    /// `.loaded` carries every case the store returned, not just the visible ones, so "No cases
    /// yet" means the store is empty rather than that the window is.
    private(set) var stage: Stage = .loading
    /// The visible cases grouped by month, most recent first — the sections the list draws. Built
    /// once per load or ownership change rather than in the view's body; empty until a load
    /// succeeds, and again after one fails.
    private(set) var months: [HistoryMonth] = []
    /// Whether to draw the locked "case file" row: free tier, and at least one case is hidden.
    private(set) var showsCaseFileRow = false
    /// The docket streak (D192): set only for an owner and only when it is 2 or more.
    private(set) var streak: Int?
    var path: [HistoryRoute] = []

    @ObservationIgnored private let caseStore: any CaseStore
    @ObservationIgnored private let clock: any EvaluationClock
    /// Every case from the last successful load; the window is applied to this, never to the store.
    @ObservationIgnored private var fetched: [SavedCase] = []
    /// Free until told otherwise, so nothing paid shows before ownership is known.
    @ObservationIgnored private var ownsCaseFile = false

    init(caseStore: any CaseStore, clock: any EvaluationClock) {
        self.caseStore = caseStore
        self.clock = clock
    }

    /// Fetches every saved case fresh. Called on every appearance of the tab, not just the first.
    func load() async {
        do {
            fetched = try await caseStore.allCases()
            applyWindow()
            transition(to: .loaded(fetched))
        } catch {
            fetched = []
            applyWindow()
            transition(to: .error(.storeUnavailable))
        }
    }

    /// Re-applies the window to the cases already fetched, without reading the store again, so a
    /// purchase or a refund shows on screen as soon as ownership changes.
    func setCaseFileOwned(_ owned: Bool) {
        ownsCaseFile = owned
        applyWindow()
    }

    private func applyWindow() {
        let today = clock.now
        let calendar = clock.calendar
        let window = HistoryWindow.apply(fetched, ownsCaseFile: ownsCaseFile, today: today, calendar: calendar)
        months = HistoryMonth.grouping(window.visible)
        showsCaseFileRow = window.hasHiddenCases

        // Only days the list can draw: a case with no revision is not a verdict requested.
        let verdictDays = Set(fetched.filter { $0.latestRevision != nil }.map(\.localDayKey))
        let run = ownsCaseFile
            ? DocketStreak.current(dayKeys: verdictDays, today: today, calendar: calendar)
            : 0
        streak = run >= 2 ? run : nil
    }

    private func transition(to newStage: Stage) {
        stage = newStage
        HistoryLog.logger.info("HISTORY stage=\(newStage.logLabel, privacy: .public)")
    }
}
