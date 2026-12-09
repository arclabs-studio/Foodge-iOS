//
//  HistoryViewModelTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 23/09/2026.
//

@testable import Foodge
import Foundation
import Testing

/// History exists purely to reflect whatever Today most recently saved, so `load()` must never
/// guard on the current stage — a reload after the fixture's scripted result changes has to show
/// the new result, not the first one.
@Suite("History view model", .tags(.unit, .critical))
@MainActor
struct HistoryViewModelTests {
    /// `ownsCaseFile` defaults to `true` so the grouping and reload tests below, which predate the
    /// seven-day free window and use keys of any age, keep their original oracles unchanged; the
    /// window tests opt in to the free tier explicitly. The clock is 18 Sep 2026, 19:30 in Madrid,
    /// next to the keys those tests use.
    private func makeSUT(
        result: Result<[SavedCase], any Error> = .success([]),
        ownsCaseFile: Bool = true
    ) -> (HistoryViewModel, HistoryFixtureCaseStore) {
        let caseStore = HistoryFixtureCaseStore(result: result)
        let clock = FixedClock(now: TestCalendar.date(2026, 9, 18, 19, 30), calendar: TestCalendar.madrid)
        let sut = HistoryViewModel(caseStore: caseStore, clock: clock)
        sut.setCaseFileOwned(ownsCaseFile)
        return (sut, caseStore)
    }

    /// `count` consecutive local days ending 18 Sep 2026, newest first.
    private func makeRun(count: Int) -> [SavedCase] {
        (0 ..< count).map { offset in
            let day = 18 - offset
            return makeSavedCase(localDayKey: day < 10 ? "2026-09-0\(day)" : "2026-09-\(day)", category: .balanced)
        }
    }

    private func visibleKeys(_ sut: HistoryViewModel) -> [String] {
        sut.months.flatMap(\.cases).map(\.localDayKey)
    }

    private func makeSavedCase(localDayKey: String, category: DinnerCategory) -> SavedCase {
        SavedCase(
            localDayKey: localDayKey,
            revisions: [
                SavedRevision(
                    id: UUID(),
                    sequence: 0,
                    createdAt: SyntheticScenarios.evaluationDate,
                    decision: VerdictDecision(
                        category: category,
                        basis: .provisional,
                        reasonCodes: [.checkInSkipped],
                        isProvisional: true,
                        ruleVersion: CheatMealAllowanceRule.ruleVersion
                    ),
                    evidence: SyntheticScenarios.modestAllowance.snapshot,
                    catalogueVersion: DishCatalogue.version,
                    dishOutcome: PersistedDishOutcome(
                        variantID: "dish.pasta.pesto",
                        family: .pasta,
                        alternativeVariantID: nil,
                        alternativeFamily: nil
                    ),
                    narrationText: nil
                ),
            ]
        )
    }

    @Test("Initial stage is loading before load() is ever called")
    func initialStageIsLoading() {
        // Given a freshly constructed view model
        let (sut, _) = makeSUT()

        // Then nothing has been fetched yet
        guard case .loading = sut.stage else {
            Issue.record("Expected .loading, got \(sut.stage.logLabel)")
            return
        }
    }

    @Test("A populated fixture loads exactly the seeded cases")
    func loadWithCasesLoadsThem() async {
        // Given a store seeded with two cases
        let seeded = [
            makeSavedCase(localDayKey: "2026-09-18", category: .balanced),
            makeSavedCase(localDayKey: "2026-09-17", category: .treat),
        ]
        let (sut, _) = makeSUT(result: .success(seeded))

        // When the list is loaded
        await sut.load()

        // Then the stage carries exactly the seeded array — full value equality, not just a count
        guard case let .loaded(cases) = sut.stage else {
            Issue.record("Expected .loaded, got \(sut.stage.logLabel)")
            return
        }
        #expect(cases == seeded)
    }

    @Test("An empty fixture loads to an empty list")
    func loadWithNoCasesLoadsEmpty() async {
        // Given a store with nothing recorded
        let (sut, _) = makeSUT(result: .success([]))

        // When the list is loaded
        await sut.load()

        // Then the stage is `.loaded([])`, not an error and not still loading
        guard case let .loaded(cases) = sut.stage else {
            Issue.record("Expected .loaded, got \(sut.stage.logLabel)")
            return
        }
        #expect(cases.isEmpty)
    }

    @Test("A throwing fixture maps to storeUnavailable")
    func loadWithFailureMapsToStoreUnavailable() async {
        // Given a store that fails to read
        let (sut, _) = makeSUT(result: .failure(FoodgeError.caseCorrupted))

        // When the list is loaded
        await sut.load()

        // Then the stage carries the one coarse mapped error, whatever the store actually threw
        guard case let .error(error) = sut.stage else {
            Issue.record("Expected .error, got \(sut.stage.logLabel)")
            return
        }
        #expect(error == .storeUnavailable)
    }

    @Test("Reloading reflects the fixture's new result, not the first one")
    func reloadingReflectsTheNewResult() async {
        // Given a first load that returned one case
        let first = [makeSavedCase(localDayKey: "2026-09-18", category: .balanced)]
        let (sut, caseStore) = makeSUT(result: .success(first))
        await sut.load()
        guard case let .loaded(firstCases) = sut.stage else {
            Issue.record("Expected .loaded, got \(sut.stage.logLabel)")
            return
        }
        #expect(firstCases == first)

        // When the fixture's scripted result changes and the list is loaded again
        let second = [
            makeSavedCase(localDayKey: "2026-09-18", category: .balanced),
            makeSavedCase(localDayKey: "2026-09-19", category: .light),
        ]
        await caseStore.setResult(.success(second))
        await sut.load()

        // Then the stage reflects the new result — an accidental stage guard added later would
        // pass every other test here while silently breaking History's reason for existing
        guard case let .loaded(secondCases) = sut.stage else {
            Issue.record("Expected .loaded, got \(sut.stage.logLabel)")
            return
        }
        #expect(secondCases == second)
    }

    // MARK: - Months

    @Test("A successful load groups the cases into months, newest month first")
    func loadGroupsTheCasesIntoMonths() async {
        // Given a store seeded with three days from October and September, newest first
        let seeded = [
            makeSavedCase(localDayKey: "2026-10-02", category: .treat),
            makeSavedCase(localDayKey: "2026-10-01", category: .light),
            makeSavedCase(localDayKey: "2026-09-18", category: .balanced),
        ]
        let (sut, _) = makeSUT(result: .success(seeded))

        // And nothing grouped before the first load
        #expect(sut.months.isEmpty)

        // When the list is loaded
        await sut.load()

        // Then the months are the two the keys name, in the order the store returned them
        #expect(sut.months.map(\.id) == ["2026-10", "2026-09"])
        #expect(sut.months.map { $0.cases.map(\.localDayKey) } == [["2026-10-02", "2026-10-01"], ["2026-09-18"]])

        // And grouping lost nothing: the same three cases, in the same order
        #expect(sut.months.flatMap(\.cases) == seeded)
    }

    @Test("Reloading replaces the months with the new result rather than keeping or adding to the old ones")
    func reloadingReplacesTheMonths() async {
        // Given a first load that returned one September day
        let first = [makeSavedCase(localDayKey: "2026-09-18", category: .balanced)]
        let (sut, caseStore) = makeSUT(result: .success(first))
        await sut.load()
        #expect(sut.months.map(\.id) == ["2026-09"])

        // When the store's result changes to a single October day and the list is loaded again
        let second = [makeSavedCase(localDayKey: "2026-10-01", category: .light)]
        await caseStore.setResult(.success(second))
        await sut.load()

        // Then the months describe the new result alone — September is gone, nothing was appended
        #expect(sut.months.map(\.id) == ["2026-10"])
        #expect(sut.months.flatMap(\.cases) == second)
    }

    @Test("A failing load after a successful one leaves no months behind")
    func failingLoadClearsTheMonths() async {
        // Given a successful load that produced a month
        let seeded = [makeSavedCase(localDayKey: "2026-09-18", category: .balanced)]
        let (sut, caseStore) = makeSUT(result: .success(seeded))
        await sut.load()
        #expect(sut.months.map(\.id) == ["2026-09"])

        // When the store starts failing and the list is loaded again
        await caseStore.setResult(.failure(FoodgeError.caseCorrupted))
        await sut.load()

        // Then the screen is in its error state and no stale month is left to be drawn
        guard case let .error(error) = sut.stage else {
            Issue.record("Expected .error, got \(sut.stage.logLabel)")
            return
        }
        #expect(error == .storeUnavailable)
        #expect(sut.months.isEmpty)
    }

    // MARK: - Case file window

    @Test("Free shows the last seven days and the case-file row")
    func freeShowsSevenDaysAndRow() async {
        // Given ten consecutive days in the store and a free person
        let seeded = makeRun(count: 10)
        let (sut, _) = makeSUT(result: .success(seeded), ownsCaseFile: false)

        // When the list is loaded
        await sut.load()

        // Then only 12-18 Sep are listed, and the row offering the rest appears
        #expect(visibleKeys(sut) == Array(seeded.prefix(7)).map(\.localDayKey))
        #expect(sut.showsCaseFileRow)
    }

    @Test("Before any ownership call the model behaves as free")
    func defaultIsFree() async {
        // Given a model built without calling setCaseFileOwned
        let caseStore = HistoryFixtureCaseStore(result: .success(makeRun(count: 10)))
        let clock = FixedClock(now: TestCalendar.date(2026, 9, 18, 19, 30), calendar: TestCalendar.madrid)
        let sut = HistoryViewModel(caseStore: caseStore, clock: clock)

        // When loaded
        await sut.load()

        // Then the window applies
        #expect(sut.months.flatMap(\.cases).count == 7)
        #expect(sut.showsCaseFileRow)
    }

    @Test("Becoming an owner shows every case without fetching again")
    func ownershipReappliesWithoutRefetch() async {
        // Given a free load of ten days
        let seeded = makeRun(count: 10)
        let (sut, caseStore) = makeSUT(result: .success(seeded), ownsCaseFile: false)
        await sut.load()
        #expect(sut.months.flatMap(\.cases).count == 7)

        // When the person buys the case file
        sut.setCaseFileOwned(true)

        // Then all ten show, the row is gone, and the store was read exactly once
        #expect(sut.months.flatMap(\.cases) == seeded)
        #expect(sut.showsCaseFileRow == false)
        #expect(await caseStore.allCasesCallCount == 1)
    }

    @Test("Losing ownership hides the old days again, still without fetching")
    func losingOwnershipHidesAgain() async {
        // Given an owner who has loaded ten days
        let seeded = makeRun(count: 10)
        let (sut, caseStore) = makeSUT(result: .success(seeded), ownsCaseFile: true)
        await sut.load()
        #expect(sut.months.flatMap(\.cases).count == 10)

        // When ownership is withdrawn
        sut.setCaseFileOwned(false)

        // Then the window returns and the row with it
        #expect(sut.months.flatMap(\.cases).count == 7)
        #expect(sut.showsCaseFileRow)
        #expect(await caseStore.allCasesCallCount == 1)
    }

    @Test("The stage keeps carrying every fetched case under the free window")
    func stageCarriesStoreTruth() async {
        // Given ten days and a free person
        let seeded = makeRun(count: 10)
        let (sut, _) = makeSUT(result: .success(seeded), ownsCaseFile: false)

        // When loaded
        await sut.load()

        // Then the stage holds all ten even though only seven are listed
        guard case let .loaded(cases) = sut.stage else {
            Issue.record("Expected .loaded, got \(sut.stage.logLabel)")
            return
        }
        #expect(cases == seeded)
    }

    @Test("The row stays hidden when nothing is older than the window")
    func rowHiddenWhenNothingHidden() async {
        // Given three recent days and a free person
        let (sut, _) = makeSUT(result: .success(makeRun(count: 3)), ownsCaseFile: false)

        // When loaded
        await sut.load()

        // Then there is nothing to unlock, so no row
        #expect(sut.showsCaseFileRow == false)
        #expect(sut.months.flatMap(\.cases).count == 3)
    }

    @Test("The row stays hidden for an owner with old cases")
    func rowHiddenForOwner() async {
        // Given ten days and an owner
        let (sut, _) = makeSUT(result: .success(makeRun(count: 10)), ownsCaseFile: true)

        // When loaded
        await sut.load()

        // Then no row
        #expect(sut.showsCaseFileRow == false)
    }

    @Test("An owner with a streak of one has no streak")
    func streakOfOneIsNil() async {
        // Given an owner with today and an older, disconnected day
        let seeded = [
            makeSavedCase(localDayKey: "2026-09-18", category: .balanced),
            makeSavedCase(localDayKey: "2026-09-10", category: .balanced),
        ]
        let (sut, _) = makeSUT(result: .success(seeded), ownsCaseFile: true)

        // When loaded
        await sut.load()

        // Then a streak of one is not worth showing
        #expect(sut.streak == nil)
    }

    @Test("An owner with a streak of two or more sees the number", arguments: [2, 10])
    func ownerStreakIsShown(length: Int) async throws {
        // Given an owner with `length` consecutive days ending today
        let (sut, _) = makeSUT(result: .success(makeRun(count: length)), ownsCaseFile: true)

        // When loaded
        await sut.load()

        // Then the streak equals the run
        let streak = try #require(sut.streak)
        #expect(streak == length)
    }

    @Test("A free person never gets a streak, even with a long run")
    func freeHasNoStreak() async {
        // Given ten consecutive days and a free person
        let (sut, _) = makeSUT(result: .success(makeRun(count: 10)), ownsCaseFile: false)

        // When loaded
        await sut.load()

        // Then no streak
        #expect(sut.streak == nil)
    }

    @Test("Ownership turns the streak on and off without a reload")
    func streakFollowsOwnership() async throws {
        // Given a free load of a five-day run
        let (sut, _) = makeSUT(result: .success(makeRun(count: 5)), ownsCaseFile: false)
        await sut.load()
        #expect(sut.streak == nil)

        // When ownership is granted, then withdrawn
        sut.setCaseFileOwned(true)
        let owned = try #require(sut.streak)
        sut.setCaseFileOwned(false)

        // Then the streak appears and disappears with it
        #expect(owned == 5)
        #expect(sut.streak == nil)
    }

    @Test("A failed load leaves no months, row or streak")
    func failedLoadClearsDerivedState() async {
        // Given an owner-then-free model with a successful long run loaded
        let (sut, caseStore) = makeSUT(result: .success(makeRun(count: 10)), ownsCaseFile: true)
        await sut.load()
        sut.setCaseFileOwned(false)
        #expect(sut.showsCaseFileRow)

        // When the store starts failing and the list reloads
        await caseStore.setResult(.failure(FoodgeError.caseCorrupted))
        await sut.load()

        // Then nothing stale is left, and toggling ownership does not resurrect it
        #expect(sut.months.isEmpty)
        #expect(sut.showsCaseFileRow == false)
        #expect(sut.streak == nil)
        sut.setCaseFileOwned(true)
        #expect(sut.months.isEmpty)
        #expect(sut.streak == nil)
    }

    @Test("A day whose case has no revision does not count toward the streak")
    func revisionlessDayBreaksTheStreak() async {
        // Given an owner with verdicts today and two days ago, and yesterday's case holding no revision
        let seeded = [
            makeSavedCase(localDayKey: "2026-09-18", category: .balanced),
            SavedCase(localDayKey: "2026-09-17", revisions: []),
            makeSavedCase(localDayKey: "2026-09-16", category: .light),
        ]
        let (sut, _) = makeSUT(result: .success(seeded), ownsCaseFile: true)

        // When loaded
        await sut.load()

        // Then yesterday is not a verdict requested: the run is today alone, so no streak shows —
        // counting the bare key would report 3
        #expect(sut.streak == nil)
    }
}

/// A scripted `CaseStore` whose `allCases()` result can be changed between calls — the seam
/// `reloadingReflectsTheNewResult` needs to prove `load()` never guards on the current stage.
///
/// Duplicated rather than reusing `PreviewCaseStore`/`TodayFixtureCaseStore` — this suite's own
/// fixture, per this codebase's established per-suite-fixture convention.
private actor HistoryFixtureCaseStore: CaseStore {
    private var result: Result<[SavedCase], any Error>
    private(set) var allCasesCallCount = 0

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
        // Not exercised this suite — History only ever reads.
        throw FoodgeError.saveFailed
    }

    @discardableResult
    func attachNarration(_: String, to _: UUID) async throws -> SavedRevision {
        // Not exercised this suite — History only ever reads.
        throw FoodgeError.revisionNotFound
    }

    func allCases() async throws -> [SavedCase] {
        allCasesCallCount += 1
        return try result.get()
    }
}
