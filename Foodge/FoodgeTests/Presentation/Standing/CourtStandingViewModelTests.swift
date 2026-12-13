//
//  CourtStandingViewModelTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 11/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// The standing reads saved cases and a failed read does not lower it (D194), and a day's case number is its
/// position among the verdict days, oldest first (D195). Thresholds below are written by hand
/// from the decision rows: 1 / 5 / 15 / 30 / 60 / 100.
@Suite("Court standing view model", .tags(.unit, .critical))
@MainActor
struct CourtStandingViewModelTests {
    private func makeSUT(
        result: Result<[SavedCase], any Error> = .success([])
    ) -> (CourtStandingViewModel, StandingFixtureCaseStore) {
        let caseStore = StandingFixtureCaseStore(result: result)
        return (CourtStandingViewModel(caseStore: caseStore), caseStore)
    }

    /// `count` consecutive days ending 18 Sep 2026, NEWEST FIRST — the order `allCases()` documents.
    /// Each case's key is the key its revision's evidence reports, so the two cannot disagree.
    private func makeDays(count: Int) throws -> [SavedCase] {
        try (0 ..< count).map { try makeCase(offset: $0) }
    }

    /// A case for the day `offset` days before 18 Sep 2026, built from a shifted evidence snapshot.
    private func makeCase(offset: Int, withRevision: Bool = true) throws -> SavedCase {
        let revision = makeRevision(offset: offset)
        let day = 18 - offset
        let expectedKey = "2026-09-" + (day < 10 ? "0\(day)" : "\(day)")
        // Hand-written key: a fixture that drifts to another day fails here, not silently later.
        try #require(revision.localDayKey == expectedKey)
        return SavedCase(localDayKey: revision.localDayKey, revisions: withRevision ? [revision] : [])
    }

    private func makeRevision(offset: Int) -> SavedRevision {
        let base = SyntheticScenarios.modestAllowance.snapshot
        let shifted = SyntheticScenarios.calendar.date(byAdding: .day, value: -offset, to: base.evaluatedAt)
            ?? base.evaluatedAt
        let evidence = EvidenceSnapshot(
            evaluatedAt: shifted,
            timeZoneIdentifier: base.timeZoneIdentifier,
            today: base.today,
            availability: base.availability,
            context: base.context,
            constraints: base.constraints,
            intake: base.intake,
            body: base.body,
            isSynthetic: base.isSynthetic
        )
        return SavedRevision(
            id: UUID(),
            sequence: 0,
            createdAt: shifted,
            decision: VerdictDecision(
                category: .balanced,
                basis: .provisional,
                reasonCodes: [.checkInSkipped],
                isProvisional: true,
                ruleVersion: CheatMealAllowanceRule.ruleVersion
            ),
            evidence: evidence,
            catalogueVersion: DishCatalogue.version,
            dishOutcome: PersistedDishOutcome(
                variantID: "dish.pasta.pesto",
                family: .pasta,
                alternativeVariantID: nil,
                alternativeFamily: nil
            ),
            narrationText: nil
        )
    }

    // MARK: - One day, several revisions

    /// Catches a count of revisions rather than of days, and a list of keys where a set is needed.
    @Test("Two revisions on one day are one day before the judge")
    func twoRevisionsOnOneDayCountOnce() async throws {
        // Given three days, the newest of which was ruled on twice
        let twice = SavedCase(
            localDayKey: makeRevision(offset: 0).localDayKey,
            revisions: [makeRevision(offset: 0), makeRevision(offset: 0)]
        )
        try #require(twice.revisions.count == 2)
        let cases = try [twice, makeCase(offset: 1), makeCase(offset: 2)]
        let (sut, _) = makeSUT(result: .success(cases))

        // When loaded
        await sut.load()

        // Then the standing is three days, not four revisions, and the twice-ruled day is still
        // case number three: no milestone, where a count of four revisions would not change that
        // but a count of five would have stamped it.
        #expect(sut.count == 3)
        #expect(sut.nextThreshold == 5)
    }

    // MARK: - Before load

    @Test("Before any load there is no rank and the first threshold is next")
    func beforeLoad() {
        // Given a view model that has not read anything
        let (sut, _) = makeSUT()

        // Then it stands at zero. Catches an implementation that defaults rank to the first rank.
        #expect(sut.count == 0)
        #expect(sut.rank == nil)
        #expect(sut.nextThreshold == 1)
    }

    // MARK: - Counting

    /// Catches a wrong threshold table, an off-by-one at an edge (`>` instead of `>=`), and a count
    /// that is not the number of days.
    @Test(
        "N days with a verdict give this count, rank and next threshold",
        arguments: [
            (days: 1, rank: 1, next: 5),
            (days: 4, rank: 1, next: 5),
            (days: 5, rank: 5, next: 15),
            (days: 14, rank: 5, next: 15),
            (days: 15, rank: 15, next: 30),
        ]
    )
    func countsRanksAndNext(days: Int, rank: Int, next: Int) async throws {
        // Given a store holding `days` consecutive days, each with a revision
        let (sut, _) = try makeSUT(result: .success(makeDays(count: days)))

        // When loaded
        await sut.load()

        // Then count, rank threshold and next threshold follow the hand-written ladder
        #expect(sut.count == days)
        let reached = try #require(sut.rank)
        #expect(reached.threshold == rank)
        #expect(sut.nextThreshold == next)
    }

    /// Catches an implementation that counts `allCases().count` instead of cases with a revision.
    @Test("A case without revisions is not a verdict day")
    func caseWithoutRevisionsIsNotCounted() async throws {
        // Given five cases of which one has no revisions
        var cases = try makeDays(count: 4)
        cases.insert(try makeCase(offset: 4, withRevision: false), at: 2)
        #expect(cases.count == 5)
        let (sut, _) = makeSUT(result: .success(cases))

        // When loaded
        await sut.load()

        // Then only four count, so the rank has not reached the threshold-5 step
        #expect(sut.count == 4)
        let reached = try #require(sut.rank)
        #expect(reached.threshold == 1)
        #expect(sut.nextThreshold == 5)
    }

    /// Catches a free-tier window (7 days) being applied to the standing.
    @Test("The standing is not windowed: ten days all count")
    func standingIsNotWindowed() async throws {
        // Given ten consecutive days
        let (sut, _) = try makeSUT(result: .success(makeDays(count: 10)))

        // When loaded
        await sut.load()

        // Then all ten count
        #expect(sut.count == 10)
    }

    // MARK: - Milestones

    /// Catches numbering by array position (newest-first input would stamp the wrong days), and a
    /// stamp on every day or on the wrong threshold.
    @Test("Milestone stamps the oldest day and the fifth-oldest, nothing between or after")
    func milestonesFollowChronologicalNumber() async throws {
        // Given six days handed over newest first: offset 5 is case 1, offset 1 is case 5
        let days = try makeDays(count: 6)
        let (sut, _) = makeSUT(result: .success(days))
        await sut.load()

        // Then case 1 carries the first rank
        let first = try #require(sut.milestone(for: makeRevision(offset: 5)))
        #expect(first.threshold == 1)
        // And case 5 carries the threshold-5 rank
        let fifth = try #require(sut.milestone(for: makeRevision(offset: 1)))
        #expect(fifth.threshold == 5)
        // And case 4 and case 6 carry nothing
        #expect(sut.milestone(for: makeRevision(offset: 2)) == nil)
        #expect(sut.milestone(for: makeRevision(offset: 0)) == nil)
    }

    /// Catches a lookup that falls back to the nearest day or to the latest case.
    @Test("A revision from a day that was never loaded has no milestone")
    func milestoneOfUnknownDayIsNil() async throws {
        // Given five loaded days (offsets 0 to 4)
        let (sut, _) = try makeSUT(result: .success(makeDays(count: 5)))
        await sut.load()

        // Then a revision from a day outside them is unstamped
        #expect(sut.milestone(for: makeRevision(offset: 9)) == nil)
    }

    // MARK: - Failure and reload

    /// Catches a failed read that resets the standing to zero (a rank disappearing).
    @Test("A failed read after a successful one keeps the standing")
    func failedReadKeepsPreviousStanding() async throws {
        // Given a successful load of five days
        let (sut, store) = try makeSUT(result: .success(makeDays(count: 5)))
        await sut.load()
        #expect(sut.count == 5)

        // When the next read fails
        await store.setResult(.failure(FoodgeError.storeUnavailable))
        await sut.load()

        // Then count, rank and the day-5 stamp are unchanged
        #expect(sut.count == 5)
        let reached = try #require(sut.rank)
        #expect(reached.threshold == 5)
        #expect(sut.nextThreshold == 15)
        let stamp = try #require(sut.milestone(for: makeRevision(offset: 0)))
        #expect(stamp.threshold == 5)
    }

    /// Catches a force-try or a crash, and a nonzero default after a failed first read.
    @Test("A failed first read leaves the standing at zero")
    func failedFirstReadLeavesZero() async {
        // Given a store that fails
        let (sut, _) = makeSUT(result: .failure(FoodgeError.storeUnavailable))

        // When loaded
        await sut.load()

        // Then nothing is invented
        #expect(sut.count == 0)
        #expect(sut.rank == nil)
        #expect(sut.nextThreshold == 1)
    }

    /// Catches a load that caches the first result forever.
    @Test("Reloading after a new day crosses to the next rank")
    func reloadReflectsNewDay() async throws {
        // Given a first load of four days
        let (sut, store) = try makeSUT(result: .success(makeDays(count: 4)))
        await sut.load()
        let before = try #require(sut.rank)
        #expect(before.threshold == 1)

        // When the store gains a fifth day and the view model reloads
        try await store.setResult(.success(makeDays(count: 5)))
        await sut.load()

        // Then the standing crosses to the threshold-5 rank and the new day is stamped
        #expect(sut.count == 5)
        let after = try #require(sut.rank)
        #expect(after.threshold == 5)
        let stamp = try #require(sut.milestone(for: makeRevision(offset: 0)))
        #expect(stamp.threshold == 5)
    }
}

/// A scripted `CaseStore` whose `allCases()` result can change between calls. This suite's own
/// fixture, per the per-suite-fixture convention.
private actor StandingFixtureCaseStore: CaseStore {
    private var result: Result<[SavedCase], any Error>

    init(result: Result<[SavedCase], any Error>) {
        self.result = result
    }

    func setResult(_ newResult: Result<[SavedCase], any Error>) {
        result = newResult
    }

    func savedCase(matching _: EvidenceSnapshot) async throws -> SavedCase? {
        nil
    }

    @discardableResult
    func recordRevision(_: NewRevisionDraft) async throws -> SavedRevision {
        // Not exercised this suite — the standing only ever reads.
        throw FoodgeError.saveFailed
    }

    @discardableResult
    func attachNarration(_: String, to _: UUID) async throws -> SavedRevision {
        // Not exercised this suite — the standing only ever reads.
        throw FoodgeError.revisionNotFound
    }

    func allCases() async throws -> [SavedCase] {
        try result.get()
    }
}
