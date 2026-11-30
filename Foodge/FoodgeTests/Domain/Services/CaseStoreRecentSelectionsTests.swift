//
//  CaseStoreRecentSelectionsTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 30/11/2026.
//

@testable import Foodge
import Foundation
import Testing

/// `recentSelections()` is a protocol extension over `allCases()`, so it is exercised here
/// against a scripted store for the shapes a real `PersistenceActor` cannot produce: a case with
/// no revisions, revisions out of order, and history far older than the selection window.
@Suite("Case store recent selections", .tags(.unit, .domain))
struct CaseStoreRecentSelectionsTests {
    private struct ScriptedCaseStore: CaseStore {
        let cases: [SavedCase]

        func savedCase(matching _: EvidenceSnapshot) async throws -> SavedCase? { nil }

        func recordRevision(_: NewRevisionDraft) async throws -> SavedRevision {
            throw FoodgeError.saveFailed
        }

        func attachNarration(_: String, to _: UUID) async throws -> SavedRevision {
            throw FoodgeError.revisionNotFound
        }

        func allCases() async throws -> [SavedCase] { cases }
    }

    private func makeSUT(_ cases: [SavedCase]) -> ScriptedCaseStore {
        ScriptedCaseStore(cases: cases)
    }

    private func makeRevision(sequence: Int, variantID: String, family: DishFamily, on date: Date) -> SavedRevision {
        SavedRevision(
            id: UUID(),
            sequence: sequence,
            // A month off the evaluation time, so an implementation dating picks by `createdAt`
            // fails every date assertion below
            createdAt: date.addingTimeInterval(-30 * 86_400),
            decision: VerdictDecision(
                category: .balanced,
                basis: .provisional,
                reasonCodes: [.checkInSkipped],
                isProvisional: true,
                ruleVersion: "1.0.0"
            ),
            evidence: EvidenceSnapshot(
                evaluatedAt: date,
                timeZoneIdentifier: "Europe/Madrid",
                today: .empty,
                availability: .readable(missing: [])
            ),
            catalogueVersion: "1.0.0",
            dishOutcome: PersistedDishOutcome(
                variantID: variantID, family: family, alternativeVariantID: nil, alternativeFamily: nil
            ),
            narrationText: nil
        )
    }

    @Test("A case with no revisions contributes nothing, and does not hide its neighbours")
    func aCaseWithNoRevisionsIsSkipped() async throws {
        // Given an empty case between two days that each have one pick
        let first = makeRevision(sequence: 0, variantID: "a", family: .burgers, on: TestCalendar.date(2026, 9, 5, 19))
        let last = makeRevision(sequence: 0, variantID: "c", family: .pizza, on: TestCalendar.date(2026, 9, 7, 19))
        let sut = makeSUT([
            SavedCase(localDayKey: "2026-09-07", revisions: [last]),
            SavedCase(localDayKey: "2026-09-06", revisions: []),
            SavedCase(localDayKey: "2026-09-05", revisions: [first])
        ])

        // When the recent selections are read
        let recent = try await sut.recentSelections()

        // Then only the two real picks come back. Force-reading `revisions[0]` would crash, and
        // an implementation that stopped at the empty case would return one entry
        #expect(Set(recent.map(\.variantID)) == ["a", "c"])
        #expect(recent.count == 2)
    }

    @Test("The latest revision is the highest sequence, not the last in the array")
    func theLatestRevisionIsChosenBySequence() async throws {
        // Given a day whose revisions arrive newest first — against `SavedCase`'s documented
        // ascending order, so this is defensive: it pins that the extension uses `latestRevision`
        // rather than trusting array position
        let day = TestCalendar.date(2026, 9, 5, 19)
        let older = makeRevision(sequence: 0, variantID: "older", family: .burgers, on: day)
        let newer = makeRevision(sequence: 1, variantID: "newer", family: .tacos, on: day)
        let sut = makeSUT([SavedCase(localDayKey: "2026-09-05", revisions: [newer, older])])

        // When the recent selections are read
        let recent = try await sut.recentSelections()

        // Then the day's pick is the higher sequence. Taking `.first` or `.last` of the array
        // would return "older"
        #expect(recent.map(\.variantID) == ["newer"])
        #expect(recent.map(\.family) == [.tacos])
    }

    @Test("History is not filtered to a window here — that stays in dish selection")
    func olderHistoryIsReturnedUnfiltered() async throws {
        // Given picks from today, ten days ago and a year ago
        let dates = [
            TestCalendar.date(2026, 9, 20, 19),
            TestCalendar.date(2026, 9, 10, 19),
            TestCalendar.date(2025, 9, 20, 19)
        ]
        let sut = makeSUT(
            dates.enumerated().map { index, date in
                SavedCase(
                    localDayKey: "day-\(index)",
                    revisions: [makeRevision(sequence: 0, variantID: "v\(index)", family: .pasta, on: date)]
                )
            }
        )

        // When the recent selections are read
        let recent = try await sut.recentSelections()

        // Then every day is present, dated by its evidence. An implementation that pre-filtered
        // to three days would drop two of them, and then `DishSelection`'s window would be dead
        // code; one that dated picks by `createdAt` would return the wrong dates
        #expect(Set(recent.map(\.date)) == Set(dates))
    }

    @Test("A failing history read is thrown, not swallowed into an empty history")
    func aFailingReadThrows() async {
        // Given a store whose history cannot be read
        struct FailingStore: CaseStore {
            func savedCase(matching _: EvidenceSnapshot) async throws -> SavedCase? { nil }
            func recordRevision(_: NewRevisionDraft) async throws -> SavedRevision { throw FoodgeError.saveFailed }
            func attachNarration(_: String, to _: UUID) async throws -> SavedRevision {
                throw FoodgeError.revisionNotFound
            }
            func allCases() async throws -> [SavedCase] { throw FixtureFailure("unreadable") }
        }

        // When the recent selections are read
        // Then the error reaches the caller, which is what lets `TodayViewModel` log
        // `recency=unreadable`. A `try?` inside the extension would return [] and fail this
        await #expect(throws: FixtureFailure.self) {
            _ = try await FailingStore().recentSelections()
        }
    }
}
