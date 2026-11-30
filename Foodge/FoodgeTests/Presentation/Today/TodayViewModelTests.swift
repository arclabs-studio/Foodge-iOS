//
//  TodayViewModelTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 21/09/2026.
//

@testable import Foodge
import Foundation
import Testing

/// Today is where a saved case must come back unregenerated, a day with nothing readable must ask
/// rather than guess, and a failed save must never be reported as saved.
///
/// Fixtures here are deliberately duplicated rather than reaching into `OnboardingViewModelTests`'
/// private types — this suite owns its own `TodayFixtureEvidenceProvider`/`TodayFixturePreferencesStore`
/// pair, plus a `TodayFixtureCaseStore` neither other suite needs.
@Suite("Today view model", .tags(.unit, .critical))
@MainActor
struct TodayViewModelTests {
    private struct SUT {
        let viewModel: TodayViewModel
        let evidence: TodayFixtureEvidenceProvider
        let preferences: TodayFixturePreferencesStore
        let caseStore: TodayFixtureCaseStore
    }

    private func makeSUT(
        snapshot: EvidenceSnapshot = SyntheticScenarios.modestAllowance.snapshot,
        evidenceFailure: (any Error)? = nil,
        preferencesDraft: PreferencesDraft = PreferencesDraft(),
        seededCase: SavedCase? = nil,
        recordFailure: (any Error)? = nil,
        history: [SavedCase] = [],
        historyFailure: (any Error)? = nil,
        clock: FixedClock = SyntheticScenarios.clock
    ) -> SUT {
        let evidence = evidenceFailure.map(TodayFixtureEvidenceProvider.init(failure:))
            ?? TodayFixtureEvidenceProvider(snapshot: snapshot)
        let preferences = TodayFixturePreferencesStore(draft: preferencesDraft)
        let caseStore = TodayFixtureCaseStore(
            seeded: seededCase,
            recordFailure: recordFailure,
            history: history,
            historyFailure: historyFailure
        )

        return SUT(
            viewModel: TodayViewModel(
                evidence: evidence,
                preferences: preferences,
                caseStore: caseStore,
                clock: clock,
                narrator: SilentNarrator()
            ),
            evidence: evidence,
            preferences: preferences,
            caseStore: caseStore
        )
    }

    private func makeSavedRevision(
        category: DinnerCategory,
        evidence: EvidenceSnapshot = SyntheticScenarios.modestAllowance.snapshot
    ) -> SavedRevision {
        SavedRevision(
            id: UUID(),
            sequence: 0,
            createdAt: evidence.evaluatedAt,
            decision: VerdictDecision(
                category: category,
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

    /// One earlier day's saved case, as the history read would return it: a single revision that
    /// recommended `outcome`, evaluated at `date`.
    private func makeHistoryDay(recommending outcome: PersistedDishOutcome, on date: Date) -> SavedCase {
        let evidence = EvidenceSnapshot(
            evaluatedAt: date,
            timeZoneIdentifier: SyntheticScenarios.calendar.timeZone.identifier,
            today: .empty,
            availability: .readable(missing: [])
        )
        let revision = SavedRevision(
            id: UUID(),
            sequence: 0,
            createdAt: date,
            decision: VerdictDecision(
                category: .balanced,
                basis: .provisional,
                reasonCodes: [.checkInSkipped],
                isProvisional: true,
                ruleVersion: CheatMealAllowanceRule.ruleVersion
            ),
            evidence: evidence,
            catalogueVersion: DishCatalogue.version,
            dishOutcome: outcome,
            narrationText: nil
        )
        return SavedCase(localDayKey: "history-\(date.timeIntervalSinceReferenceDate)", revisions: [revision])
    }

    // MARK: - Recency (D139, D160, D164)

    @Test("Yesterday's dish is not picked again when the category offers another")
    func yesterdaysDishIsNotRepicked() async throws {
        // Given the dish rotation alone picks for today. The oracle is the app's own answer with
        // an empty history, so no catalogue order has to be predicted here
        let baselineSUT = makeSUT()
        await baselineSUT.viewModel.requestVerdict()
        let baseline = try #require(await baselineSUT.caseStore.recordedDrafts.first)

        // And yesterday's saved case recommended exactly that dish
        let yesterday = try #require(
            SyntheticScenarios.calendar.date(byAdding: .day, value: -1, to: SyntheticScenarios.clock.now)
        )
        let sut = makeSUT(history: [makeHistoryDay(recommending: baseline.dishOutcome, on: yesterday)])

        // When today's verdict is requested
        await sut.viewModel.requestVerdict()

        // Then the same category is ruled, but the dish differs. Dropping `recentSelections` from
        // the request reproduces the baseline pick and fails the last line
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        #expect(recorded.decision.category == baseline.decision.category)
        #expect(recorded.dishOutcome.variantID != baseline.dishOutcome.variantID)
    }

    @Test("A history that cannot be read still delivers the verdict, by rotation alone")
    func anUnreadableHistoryStillDeliversTheVerdict() async throws {
        // Given the rotation-only pick, and a store whose history read throws
        let baselineSUT = makeSUT()
        await baselineSUT.viewModel.requestVerdict()
        let baseline = try #require(await baselineSUT.caseStore.recordedDrafts.first)
        let sut = makeSUT(historyFailure: FixtureFailure("history unreadable"))

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then it still reaches the verdict stage with exactly one recorded revision, naming the
        // dish rotation alone would. Letting the throw escape `finish` fails the stage and the
        // count; substituting any other fallback fails the dish
        guard case .verdict = sut.viewModel.stage else {
            Issue.record("Expected .verdict, got \(sut.viewModel.stage.logLabel)")
            return
        }
        #expect(await sut.caseStore.recordedDrafts.count == 1)
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        #expect(recorded.dishOutcome.variantID == baseline.dishOutcome.variantID)
    }

    @Test("A request cancelled while reading history records nothing")
    func aCancelledHistoryReadRecordsNothing() async {
        // Given a store whose history read is cancelled
        let sut = makeSUT(historyFailure: CancellationError())

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then it returns to gathering with nothing recorded. Treating the cancellation as an
        // unreadable history would record a rotation-only verdict the user abandoned
        guard case .gathering = sut.viewModel.stage else {
            Issue.record("Expected .gathering, got \(sut.viewModel.stage.logLabel)")
            return
        }
        #expect(await sut.caseStore.recordedDrafts.isEmpty)
    }

    // MARK: - Reopening

    @Test("Reopening a saved case never reads Health")
    func reopeningNeverReadsHealth() async {
        // Given a case already saved for today
        let revision = makeSavedRevision(category: .treat)
        let saved = SavedCase(localDayKey: "2026-09-18", revisions: [revision])
        let sut = makeSUT(seededCase: saved)

        // When the screen appears
        await sut.viewModel.onAppear()

        // Then the saved verdict is shown directly — Health was never touched
        #expect(sut.viewModel.currentRevision == revision)
        #expect(await sut.evidence.callCount == 0)
    }

    @Test("With no saved case, requesting a verdict reads Health and records exactly once")
    func noSavedCaseEvaluatesAndRecordsOnce() async throws {
        // Given no saved case, and a day well above the recorded pattern
        let sut = makeSUT(snapshot: SyntheticScenarios.generousAllowance.snapshot)
        await sut.viewModel.onAppear()

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then Health was read once and exactly one revision was recorded
        #expect(await sut.evidence.callCount == 1)
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        #expect(await sut.caseStore.recordedDrafts.count == 1)
        #expect(recorded.evidence == SyntheticScenarios.generousAllowance.snapshot)
    }

    // MARK: - The allowance

    @Test("A generous allowance rules directly, with no check-in")
    func aGenerousAllowanceRulesDirectly() async {
        // Given a day that leaves 45% of its maintenance unspent
        let sut = makeSUT(snapshot: SyntheticScenarios.generousAllowance.snapshot)

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then it rules treat directly, never pausing for a check-in
        guard case .verdict = sut.viewModel.stage else {
            Issue.record("Expected .verdict, got \(sut.viewModel.stage.logLabel)")
            return
        }
        #expect(sut.viewModel.currentRevision?.decision.category == .treat)
    }

    @Test("A slim allowance rules light without asking anything")
    func aSlimAllowanceRulesLight() async throws {
        // Given a quiet day and a heavy lunch, leaving 12% of maintenance
        let sut = makeSUT(snapshot: SyntheticScenarios.slimAllowance.snapshot)

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then it rules light from the figures themselves. Nothing is asked first: the old rule
        // had to check whether a low reading was real, because it compared today against a
        // fortnight; an allowance is measured against today's own maintenance and needs no such
        // question (D111 supersedes D12 and D56).
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        #expect(recorded.decision.category == .light)
        #expect(recorded.evidence.today == SyntheticScenarios.slimAllowance.snapshot.today)
    }

    @Test("A day with no readable active energy asks instead of inventing a figure")
    func noActiveEnergyPausesForTheSelfReport() async {
        // Given nothing readable at all
        let sut = makeSUT(snapshot: SyntheticScenarios.noHealthData.snapshot)

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then the flow pauses for the check-in, and nothing has been recorded
        guard case .needsSelfReport = sut.viewModel.stage else {
            Issue.record("Expected .needsSelfReport, got \(sut.viewModel.stage.logLabel)")
            return
        }
        #expect(await sut.caseStore.recordedDrafts.isEmpty)
    }

    @Test("An unanswered intake check-in is not an intake of zero")
    func anUnansweredQuestionnaireIsNotAZero() async {
        // Given a day Health recorded energy for but logged no food, and a user who answered
        // nothing
        let sut = makeSUT(snapshot: SyntheticScenarios.estimatedIntake.snapshot.attaching(intake: nil, body: nil))

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then there is no intake basis, so the check-in is asked for rather than the whole of
        // maintenance being handed over as an allowance
        guard case .needsSelfReport = sut.viewModel.stage else {
            Issue.record("Expected .needsSelfReport, got \(sut.viewModel.stage.logLabel)")
            return
        }
    }

    @Test("Answering the intake check-in supplies the figure Health did not")
    func answeringTheCheckInSuppliesIntake() async throws {
        // Given the same day, with breakfast and lunch answered on the check-in
        let sut = makeSUT(snapshot: SyntheticScenarios.estimatedIntake.snapshot.attaching(intake: nil, body: nil))
        sut.viewModel.breakfast = .light
        sut.viewModel.lunch = .normal

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then 200 + 650 is the intake, it is recorded as an estimate, and the questionnaire is
        // saved with the evidence so a reopened case can say where the figure came from
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        guard case let .energyBalance(allowance) = recorded.decision.basis else {
            Issue.record("Expected an energy-balance basis.")
            return
        }
        #expect(allowance.intakeKilocalories == 850)
        #expect(allowance.intakeIsEstimated)
        #expect(recorded.evidence.intake == IntakeQuestionnaire(breakfast: .light, lunch: .normal))
    }

    @Test("Health's own food total replaces the check-in rather than adding to it")
    func recordedIntakeReplacesTheCheckIn() async throws {
        // Given a day Health did log food for, and a user who also answered the check-in
        let sut = makeSUT(snapshot: SyntheticScenarios.modestAllowance.snapshot)
        sut.viewModel.breakfast = .heavy
        sut.viewModel.lunch = .heavy

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then the recorded 1460 stands alone — never 1460 plus 1650
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        guard case let .energyBalance(allowance) = recorded.decision.basis else {
            Issue.record("Expected an energy-balance basis.")
            return
        }
        #expect(allowance.intakeKilocalories == 1460)
        #expect(allowance.intakeIsEstimated == false)
    }

    @Test("Stored body basics supply resting energy when Health has none")
    func storedBodyBasicsSupplyRestingEnergy() async throws {
        // Given a day with no basal samples, and body basics in the store
        let body = BodyBasics(sex: .male, ageYears: 35, heightCentimetres: 175, weightKilograms: 70)
        let sut = makeSUT(
            snapshot: SyntheticScenarios.estimatedResting.snapshot.attaching(intake: nil, body: nil),
            preferencesDraft: PreferencesDraft(bodyBasics: body)
        )

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then resting is the published equation prorated across 19.5 of the day's 24 hours,
        // computed here rather than read back from the rule
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        guard case let .energyBalance(allowance) = recorded.decision.basis else {
            Issue.record("Expected an energy-balance basis.")
            return
        }
        #expect(allowance.restingKilocalories.isApproximately(1623.75 * (19.5 / 24.0)))
        #expect(allowance.restingIsEstimated)
        #expect(recorded.evidence.body == body)
    }

    @Test("Without body basics a day with no resting energy asks instead")
    func noBodyBasicsMeansNoRestingBasis() async {
        // Given the same day and an empty store
        let sut = makeSUT(
            snapshot: SyntheticScenarios.estimatedResting.snapshot.attaching(intake: nil, body: nil),
            preferencesDraft: PreferencesDraft()
        )

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then nothing is invented: the check-in is asked for
        guard case .needsSelfReport = sut.viewModel.stage else {
            Issue.record("Expected .needsSelfReport, got \(sut.viewModel.stage.logLabel)")
            return
        }
    }

    // MARK: - The self-report fallback

    @Test(
        "Each self-report choice maps to its own category, from the user's own account",
        arguments: [
            (SelfReportedActivity.more, DinnerCategory.treat),
            (SelfReportedActivity.usual, DinnerCategory.balanced),
            (SelfReportedActivity.less, DinnerCategory.light)
        ]
    )
    func selfReportMapsToCategory(report: SelfReportedActivity, expected: DinnerCategory) async throws {
        // Given no usable recorded comparison at all
        let sut = makeSUT(snapshot: SyntheticScenarios.noHealthData.snapshot)
        await sut.viewModel.requestVerdict()

        // When the user answers the self-report check-in
        await sut.viewModel.submitSelfReport(report)

        // Then the verdict is recorded from their own account
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        #expect(recorded.decision.category == expected)
        #expect(recorded.decision.basis == .selfReported(report))
    }

    @Test("Skipping the self-report check-in produces a provisional balanced verdict")
    func skippingSelfReportIsProvisionalBalanced() async throws {
        // Given no usable recorded comparison at all
        let sut = makeSUT(snapshot: SyntheticScenarios.noHealthData.snapshot)
        await sut.viewModel.requestVerdict()

        // When the user skips the check-in
        await sut.viewModel.submitSelfReport(nil)

        // Then the verdict is a provisional balanced, not a guess dressed up as a real one
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        #expect(recorded.decision.category == .balanced)
        #expect(recorded.decision.isProvisional)
        #expect(recorded.decision.basis == .provisional)
    }

    // MARK: - Reading failures

    @Test("A failed evidence read is reported honestly, and nothing is recorded")
    func evidenceReadFailureReportsHonestly() async {
        // Given a Health read that will not complete
        let sut = makeSUT(evidenceFailure: FixtureFailure("the read did not complete"))

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then the failure is visible, and nothing was recorded
        guard case .evidenceUnavailable = sut.viewModel.stage else {
            Issue.record("Expected .evidenceUnavailable, got \(sut.viewModel.stage.logLabel)")
            return
        }
        #expect(await sut.caseStore.recordedDrafts.isEmpty)
    }

    @Test("A failed read still lets the user’s own account reach a verdict")
    func failedEvidenceReadStillOffersTheSelfReport() async throws {
        // Given a Health read that will not complete — the state of a phone whose Health has
        // never been authorized, where the retry throws exactly as the first attempt did
        let sut = makeSUT(evidenceFailure: FixtureFailure("the read did not complete"))
        await sut.viewModel.requestVerdict()

        // When the user answers the self-report rather than retrying
        await sut.viewModel.submitSelfReport(.usual)

        // Then a verdict is recorded from their own account, over evidence that says plainly
        // that nothing could be read — never that the day was empty, never that it was refused
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        #expect(recorded.decision.category == .balanced)
        #expect(recorded.decision.basis == .selfReported(.usual))
        #expect(recorded.evidence.availability == .unreadable)
        #expect(recorded.evidence.today.hasAnyReading == false)
    }

    @Test("A cancelled evidence read puts back gathering, not a failure the user did not cause")
    func cancelledEvidenceReadRevertsToGathering() async {
        // Given a Health read that is cancelled rather than failing
        let sut = makeSUT(evidenceFailure: CancellationError())

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then the user is back where they started
        guard case .gathering = sut.viewModel.stage else {
            Issue.record("Expected .gathering, got \(sut.viewModel.stage.logLabel)")
            return
        }
    }

    // MARK: - Saving

    @Test("A failed save keeps the computed decision visible, with a retry")
    func failedSaveKeepsDecisionVisible() async {
        // Given a store that will refuse the write
        let sut = makeSUT(snapshot: SyntheticScenarios.generousAllowance.snapshot, recordFailure: FoodgeError.saveFailed)

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then the computed decision stays visible with the failure, never reported as saved
        guard case let .saveFailed(draft, error) = sut.viewModel.stage else {
            Issue.record("Expected .saveFailed, got \(sut.viewModel.stage.logLabel)")
            return
        }
        #expect(error == .saveFailed)
        #expect(draft.decision.category == .treat)
    }

    @Test("Retrying a failed save with the same draft can complete it")
    func retryingFailedSaveCanSucceed() async {
        // Given a save that failed
        let sut = makeSUT(snapshot: SyntheticScenarios.generousAllowance.snapshot, recordFailure: FoodgeError.saveFailed)
        await sut.viewModel.requestVerdict()
        guard case let .saveFailed(originalDraft, _) = sut.viewModel.stage else {
            Issue.record("Expected the first save to fail")
            return
        }

        // When the store recovers and the user retries
        await sut.caseStore.stopFailing()
        await sut.viewModel.retrySave()

        // Then the same draft is recorded, once
        guard case .verdict = sut.viewModel.stage else {
            Issue.record("Expected .verdict after a successful retry")
            return
        }
        #expect(await sut.caseStore.recordedDrafts.count == 1)
        #expect(await sut.caseStore.recordedDrafts.first?.decision == originalDraft.decision)
    }

    // MARK: - The dish pick

    @Test("A vegan day is given a dish its diet allows, and it is recorded")
    func theDietProfileDecidesWhichDishIsRecorded() async throws {
        // Given someone whose stored diet is vegan
        let sut = makeSUT(
            snapshot: SyntheticScenarios.modestAllowance.snapshot,
            preferencesDraft: PreferencesDraft(dietProfile: .vegan)
        )

        // When a verdict is requested
        await sut.viewModel.requestVerdict()

        // Then the recorded dish is one the vegan diet admits. The oracle is the catalogue's own
        // declaration, read back by id — this fails if `finish()` stops passing the stored
        // constraints into the pick, which is exactly how a vegetarian gets offered a burger
        guard case .verdict = sut.viewModel.stage else {
            Issue.record("Expected .verdict, got \(sut.viewModel.stage.logLabel)")
            return
        }
        let recorded = try #require(await sut.caseStore.recordedDrafts.first)
        let entry = try #require(DishCatalogue.entries.first { $0.id == recorded.dishOutcome.variantID })
        #expect(entry.variant.diets.contains(.vegan))
        #expect(entry.category == recorded.decision.category)
    }
}

// MARK: - Fixtures

/// Produces nothing at all — narration is not this suite's subject, and a narrator that never
/// answers leaves every assertion here about the verdict itself. See
/// `TodayNarrationViewModelTests` for the narration contract.
private struct SilentNarrator: VerdictNarrator {
    func flourish(for _: VerdictDecision, dishName _: String) async -> String? {
        nil
    }
}

/// Returns a scripted snapshot and remembers exactly what it was asked for — duplicated from
/// `OnboardingViewModelTests`' fixture of the same shape rather than shared, per this suite's own
/// scope.
private actor TodayFixtureEvidenceProvider: HealthEvidenceProvider {
    private let result: Result<EvidenceSnapshot, any Error>
    private(set) var callCount = 0
    private(set) var receivedContexts: [DailyContext] = []
    private(set) var receivedConstraints: [DietaryConstraints] = []

    init(snapshot: EvidenceSnapshot) {
        result = .success(snapshot)
    }

    init(failure: any Error) {
        result = .failure(failure)
    }

    func snapshot(
        at _: Date,
        calendar _: Calendar,
        context: DailyContext,
        constraints: DietaryConstraints
    ) async throws -> EvidenceSnapshot {
        callCount += 1
        receivedContexts.append(context)
        receivedConstraints.append(constraints)
        return try result.get()
    }
}

/// Holds one draft in memory, standing in for the saved preferences `TodayViewModel` reads.
private actor TodayFixturePreferencesStore: PreferencesStore {
    private var draft: PreferencesDraft?

    init(draft: PreferencesDraft?) {
        self.draft = draft
    }

    func savePreferences(_ draft: PreferencesDraft) async throws {
        self.draft = draft
    }

    func preferences() async throws -> PreferencesDraft? {
        draft
    }
}

/// A scripted `CaseStore`: one seeded case to reopen, and every recorded revision kept for
/// assertion — the seam that proves a failed save is never reported as saved.
private actor TodayFixtureCaseStore: CaseStore {
    private let seeded: SavedCase?
    private var recordFailure: (any Error)?
    private let history: [SavedCase]
    private let historyFailure: (any Error)?
    private(set) var recordedDrafts: [NewRevisionDraft] = []

    init(
        seeded: SavedCase?,
        recordFailure: (any Error)?,
        history: [SavedCase] = [],
        historyFailure: (any Error)? = nil
    ) {
        self.seeded = seeded
        self.recordFailure = recordFailure
        self.history = history
        self.historyFailure = historyFailure
    }

    /// Lets a scripted failure be cleared, so a retry can be exercised.
    func stopFailing() {
        recordFailure = nil
    }

    func savedCase(matching _: EvidenceSnapshot) async throws -> SavedCase? {
        seeded
    }

    @discardableResult
    func recordRevision(_ draft: NewRevisionDraft) async throws -> SavedRevision {
        if let recordFailure {
            throw recordFailure
        }
        recordedDrafts.append(draft)
        return SavedRevision(
            id: UUID(),
            sequence: recordedDrafts.count - 1,
            createdAt: draft.evidence.evaluatedAt,
            decision: draft.decision,
            evidence: draft.evidence,
            catalogueVersion: draft.catalogueVersion,
            dishOutcome: draft.dishOutcome,
            narrationText: nil
        )
    }

    @discardableResult
    func attachNarration(_: String, to _: UUID) async throws -> SavedRevision {
        // Not exercised this suite — see `TodayNarrationViewModelTests`.
        throw FoodgeError.revisionNotFound
    }

    /// The scripted history `recentSelections()` reads through, or a scripted failure for it.
    /// Never includes `recordedDrafts` — a verdict recorded in this run is not yesterday's.
    func allCases() async throws -> [SavedCase] {
        if let historyFailure {
            throw historyFailure
        }
        return history
    }
}
