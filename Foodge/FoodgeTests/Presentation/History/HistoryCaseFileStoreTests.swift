//
//  HistoryCaseFileStoreTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 09/12/2026.
//

import Foundation
import SwiftData
import Testing
@testable import Foodge

/// The case file against real saved cases: the window cuts the day keys the real store writes at
/// the right edge, and ownership changes move the visible count 7 → 10 → 7 with the store read once.
///
/// What this does **not** prove today: that gating never deletes. `CaseStore` has no delete method
/// and `HistoryViewModel` only ever calls `allCases()`, so "never deletes" is structural — the view
/// model has no write path. The store-count reads after each change cannot fail against today's
/// code; they are kept as a regression guard in case a delete or prune seam is ever added to
/// `CaseStore` and reached from History.
@Suite("History case file against a real store", .tags(.integration, .critical))
@MainActor
struct HistoryCaseFileStoreTests {
    private let clock = FixedClock(now: TestCalendar.date(2026, 9, 18, 19, 30), calendar: TestCalendar.madrid)

    /// A real in-memory store with ten consecutive Madrid days (9-18 Sep 2026) recorded.
    private func makeSUT(ownsCaseFile: Bool) async throws -> (HistoryViewModel, PersistenceActor) {
        let store = PersistenceActor(modelContainer: try ContainerFactory.makeInMemory())
        for day in 9 ... 18 {
            let evidence = EvidenceSnapshot(
                evaluatedAt: TestCalendar.date(2026, 9, day, 19, 30),
                timeZoneIdentifier: "Europe/Madrid",
                today: .empty,
                availability: .readable(missing: [])
            )
            let draft = NewRevisionDraft(
                decision: VerdictDecision(
                    category: .balanced,
                    basis: .provisional,
                    reasonCodes: [.checkInSkipped],
                    isProvisional: true,
                    ruleVersion: "1.0.0"
                ),
                evidence: evidence,
                catalogueVersion: "1.0.0",
                dishOutcome: PersistedDishOutcome(
                    variantID: "burger.classic", family: .burgers, alternativeVariantID: nil, alternativeFamily: nil
                )
            )
            try await store.recordRevision(draft)
        }
        let sut = HistoryViewModel(caseStore: store, clock: clock)
        sut.setCaseFileOwned(ownsCaseFile)
        return (sut, store)
    }

    @Test("Against a real store the window shows 7, then 10, then 7, and the store still reads 10")
    func gatingNeverDeletes() async throws {
        // Given ten recorded days and a free person
        let (sut, store) = try await makeSUT(ownsCaseFile: false)
        #expect(try await store.allCases().count == 10)

        // When the list loads under the free window
        await sut.load()

        // Then seven days are visible and the store still holds ten
        #expect(sut.months.flatMap(\.cases).count == 7)
        #expect(Set(sut.months.flatMap(\.cases).map(\.localDayKey)) == [
            "2026-09-12", "2026-09-13", "2026-09-14", "2026-09-15", "2026-09-16", "2026-09-17", "2026-09-18",
        ])
        #expect(try await store.allCases().count == 10)

        // When the case file is bought
        sut.setCaseFileOwned(true)

        // Then all ten are visible and the store is untouched
        #expect(sut.months.flatMap(\.cases).count == 10)
        #expect(try await store.allCases().count == 10)

        // When the entitlement lapses (refund)
        sut.setCaseFileOwned(false)

        // Then seven are visible again and the same ten are still stored
        #expect(sut.months.flatMap(\.cases).count == 7)
        #expect(try await store.allCases().count == 10)

        // And a fresh load after the lapse also leaves the store at ten
        await sut.load()
        #expect(sut.months.flatMap(\.cases).count == 7)
        #expect(try await store.allCases().count == 10)
    }
}
