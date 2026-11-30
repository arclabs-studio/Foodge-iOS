//
//  CaseStoreTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 21/09/2026.
//

import Foundation
import SwiftData
import Testing
@testable import Foodge

/// Reopening a case without regenerating it, an honest new revision on every explicit save, and
/// an appeal that never drifts onto the wrong revision are the whole contract `CaseStore` exists
/// to keep.
@Suite("Case store", .tags(.integration, .critical))
struct CaseStoreTests {

    // MARK: - Fixtures

    private func makeSUT() throws -> PersistenceActor {
        PersistenceActor(modelContainer: try ContainerFactory.makeInMemory())
    }

    private func makeStoreURL() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: "FoodgeTests-\(UUID().uuidString)")
            .appendingPathExtension("store")
    }

    private func makeEvidence(day: Int, hour: Int = 19, minute: Int = 30) -> EvidenceSnapshot {
        EvidenceSnapshot(
            evaluatedAt: TestCalendar.date(2026, 9, day, hour, minute),
            timeZoneIdentifier: "Europe/Madrid",
            today: .empty,
            availability: .readable(missing: [])
        )
    }

    private func makeDecision(category: DinnerCategory = .balanced) -> VerdictDecision {
        VerdictDecision(
            category: category,
            basis: .provisional,
            reasonCodes: [.checkInSkipped],
            isProvisional: true,
            ruleVersion: "1.0.0"
        )
    }

    private func makeDishOutcome(variantID: String = "burger.classic") -> PersistedDishOutcome {
        PersistedDishOutcome(variantID: variantID, family: .burgers, alternativeVariantID: nil, alternativeFamily: nil)
    }

    private func makeDraft(
        evidence: EvidenceSnapshot,
        decision: VerdictDecision? = nil,
        catalogueVersion: String = "1.0.0",
        dishOutcome: PersistedDishOutcome? = nil
    ) -> NewRevisionDraft {
        NewRevisionDraft(
            decision: decision ?? makeDecision(),
            evidence: evidence,
            catalogueVersion: catalogueVersion,
            dishOutcome: dishOutcome ?? makeDishOutcome()
        )
    }

    // MARK: - Reopening

    @Test("Reopening returns the saved decision without regenerating")
    func reopeningReturnsTheSavedDecision() async throws {
        // Given a revision recorded for one day's evidence
        let sut = try makeSUT()
        let evidence = makeEvidence(day: 5)
        let draft = makeDraft(evidence: evidence, decision: makeDecision(category: .treat))

        try await sut.recordRevision(draft)

        // When that same evidence is used to reopen the case
        let saved = try await sut.savedCase(matching: evidence)

        // Then it returns exactly the recorded decision, catalogue version and dish outcome —
        // never a freshly regenerated one
        let stored = try #require(saved)
        #expect(stored.revisions.count == 1)
        let revision = try #require(stored.latestRevision)
        #expect(revision.decision == draft.decision)
        #expect(revision.evidence == draft.evidence)
        #expect(revision.catalogueVersion == draft.catalogueVersion)
        #expect(revision.dishOutcome == draft.dishOutcome)
        #expect(revision.sequence == 0)
    }

    @Test("An unrecorded day returns no saved case")
    func anUnrecordedDayReturnsNoSavedCase() async throws {
        // Given a store with nothing recorded
        let sut = try makeSUT()

        // When a day that was never saved is looked up
        let saved = try await sut.savedCase(matching: makeEvidence(day: 9))

        // Then there is nothing to reopen
        #expect(saved == nil)
    }

    // MARK: - Revisions

    @Test("An explicit second save creates a new revision, the first preserved")
    func aSecondSaveCreatesANewRevision() async throws {
        // Given a case already recorded for one day
        let sut = try makeSUT()
        let evidence = makeEvidence(day: 5)
        let first = makeDraft(evidence: evidence, decision: makeDecision(category: .treat))
        try await sut.recordRevision(first)

        // When an explicit second save records different evidence for the same local day
        let secondEvidence = makeEvidence(day: 5, hour: 20, minute: 0)
        let second = makeDraft(evidence: secondEvidence, decision: makeDecision(category: .light))
        try await sut.recordRevision(second)

        // Then both revisions exist in order, and the first is unchanged
        let saved = try #require(try await sut.savedCase(matching: evidence))
        #expect(saved.revisions.count == 2)

        let ordered = saved.revisions.sorted { $0.sequence < $1.sequence }
        #expect(ordered[0].sequence == 0)
        #expect(ordered[0].decision == first.decision)
        #expect(ordered[0].evidence == first.evidence)
        #expect(ordered[1].sequence == 1)
        #expect(ordered[1].decision == second.decision)
    }

    @Test("Two different local days never collide")
    func twoDifferentLocalDaysNeverCollide() async throws {
        // Given revisions recorded for two consecutive days
        let sut = try makeSUT()
        let dayFive = makeEvidence(day: 5)
        let daySix = makeEvidence(day: 6)
        try await sut.recordRevision(makeDraft(evidence: dayFive, decision: makeDecision(category: .treat)))
        try await sut.recordRevision(makeDraft(evidence: daySix, decision: makeDecision(category: .light)))

        // When each day is looked up on its own
        let savedFive = try #require(try await sut.savedCase(matching: dayFive))
        let savedSix = try #require(try await sut.savedCase(matching: daySix))

        // Then each surfaces only its own revision
        #expect(savedFive.revisions.count == 1)
        #expect(savedFive.latestRevision?.decision.category == .treat)
        #expect(savedSix.revisions.count == 1)
        #expect(savedSix.latestRevision?.decision.category == .light)
    }

    // MARK: - Narration

    @Test("Attached narration survives a round trip")
    func attachedNarrationSurvivesARoundTrip() async throws {
        // Given a recorded revision with no narration
        let sut = try makeSUT()
        let evidence = makeEvidence(day: 5)
        let revision = try await sut.recordRevision(makeDraft(evidence: evidence))
        #expect(revision.narrationText == nil)

        // When a validated line is attached to it
        let updated = try await sut.attachNarration("The court is amused.", to: revision.id)

        // Then the returned revision carries it, and so does the one read back from the store
        #expect(updated.narrationText == "The court is amused.")
        let saved = try #require(try await sut.savedCase(matching: evidence))
        #expect(saved.latestRevision?.narrationText == "The court is amused.")
    }

    @Test("Narration addressed to an unknown revision fails honestly")
    func narrationForAnUnknownRevisionFailsHonestly() async throws {
        // Given a case with one recorded revision
        let sut = try makeSUT()
        let evidence = makeEvidence(day: 5)
        let revision = try await sut.recordRevision(makeDraft(evidence: evidence))

        // When narration is addressed to a revision id that does not exist
        await #expect(throws: FoodgeError.revisionNotFound) {
            try await sut.attachNarration("The court is amused.", to: UUID())
        }

        // Then nothing was written to the real revision either
        let saved = try #require(try await sut.savedCase(matching: evidence))
        #expect(saved.revisions.first { $0.id == revision.id }?.narrationText == nil)
    }

    @Test("Narration is write-once — the first line stands")
    func narrationIsWriteOnce() async throws {
        // Given a revision that already carries narration
        let sut = try makeSUT()
        let evidence = makeEvidence(day: 5)
        let revision = try await sut.recordRevision(makeDraft(evidence: evidence))
        try await sut.attachNarration("The first remark.", to: revision.id)

        // When a second line is attached to the same revision
        let returned = try await sut.attachNarration("A different remark.", to: revision.id)

        // Then the first one stands, in the return value and in the store — reopening a case must
        // be stable, so narration can never be overwritten
        #expect(returned.narrationText == "The first remark.")
        let saved = try #require(try await sut.savedCase(matching: evidence))
        #expect(saved.latestRevision?.narrationText == "The first remark.")
    }

    // MARK: - Real store reopening

    @Test("A revision written to a real store is still there when it is reopened")
    func revisionsSurviveContainerReopen() async throws {
        // Given a revision recorded through one container at an on-disk location
        let url = makeStoreURL()
        let evidence = makeEvidence(day: 5)
        let draft = makeDraft(evidence: evidence, decision: makeDecision(category: .treat))

        let first = try ContainerFactory.make(at: url)
        try await PersistenceActor(modelContainer: first).recordRevision(draft)

        // When a completely separate container is opened on the same file
        let second = try ContainerFactory.make(at: url)
        let reloaded = try await PersistenceActor(modelContainer: second).savedCase(matching: evidence)

        // Then the revision is still there, intact
        let stored = try #require(reloaded)
        #expect(stored.revisions.count == 1)
        #expect(stored.latestRevision?.decision == draft.decision)
        #expect(stored.latestRevision?.evidence == draft.evidence)
        #expect(stored.latestRevision?.dishOutcome == draft.dishOutcome)
    }

    // MARK: - Failure honesty

    @Test("A failed save is reported as a thrown error, never a false success")
    func aFailedSaveIsNeverReportedAsASuccess() async throws {
        // Given a case already recorded in a real, on-disk store, then closed
        let url = makeStoreURL()
        try await PersistenceActor(modelContainer: try ContainerFactory.make(at: url))
            .recordRevision(makeDraft(evidence: makeEvidence(day: 5)))

        // When the store file is made read-only before a fresh connection opens it — an already
        // open connection keeps a permission check made at open time, so the write has to come
        // from a new one to genuinely fail. Assumes the test runs as a normal user, not root:
        // root bypasses 0o444, which would fail this test loudly rather than falsely pass it.
        let storePath = url.path(percentEncoded: false)
        try FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: storePath)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: storePath) }

        // Then the failure is reported as ``FoodgeError/saveFailed`` — never silently as a save
        await #expect(throws: FoodgeError.saveFailed) {
            let sut = PersistenceActor(modelContainer: try ContainerFactory.make(at: url))
            try await sut.recordRevision(makeDraft(evidence: makeEvidence(day: 6)))
        }
    }

    // MARK: - allCases

    @Test("An empty store returns no cases")
    func allCasesOnAnEmptyStoreReturnsNone() async throws {
        // Given a store with nothing recorded
        let sut = try makeSUT()

        // When every case is fetched
        let cases = try await sut.allCases()

        // Then there is nothing to return
        #expect(cases.isEmpty)
    }

    @Test("Cases recorded out of order come back most-recent-day-first")
    func allCasesReturnsMostRecentDayFirst() async throws {
        // Given three days recorded out of chronological order
        let sut = try makeSUT()
        try await sut.recordRevision(makeDraft(evidence: makeEvidence(day: 5)))
        try await sut.recordRevision(makeDraft(evidence: makeEvidence(day: 7)))
        try await sut.recordRevision(makeDraft(evidence: makeEvidence(day: 6)))

        // When every case is fetched
        let cases = try await sut.allCases()

        // Then they come back most-recent-day-first — exact order is the oracle, not just a count
        #expect(cases.map(\.localDayKey) == ["2026-09-07", "2026-09-06", "2026-09-05"])
    }

    @Test("A day with two revisions shares the real decode path")
    func allCasesDecodesMultipleRevisionsInOrder() async throws {
        // Given a day with two revisions, the second recorded after the first
        let sut = try makeSUT()
        let evidence = makeEvidence(day: 5)
        try await sut.recordRevision(makeDraft(evidence: evidence, decision: makeDecision(category: .treat)))
        let secondEvidence = makeEvidence(day: 5, hour: 20, minute: 0)
        try await sut.recordRevision(makeDraft(evidence: secondEvidence, decision: makeDecision(category: .light)))

        // When every case is fetched
        let cases = try await sut.allCases()

        // Then the revisions stay ascending by sequence, and the latest is the second one recorded
        // — proving `allCases()` shares the real decode path, not a shortcut
        let theCase = try #require(cases.first)
        #expect(theCase.revisions.map(\.sequence) == [0, 1])
        #expect(theCase.latestRevision?.decision.category == .light)
    }

    @Test("A corrupted day is skipped, the rest of the list survives")
    func allCasesSkipsACorruptedDay() async throws {
        // Given one valid day recorded through the actor, the normal path
        let container = try ContainerFactory.makeInMemory()
        let sut = PersistenceActor(modelContainer: container)
        try await sut.recordRevision(makeDraft(evidence: makeEvidence(day: 5), decision: makeDecision(category: .treat)))

        // And a second day inserted directly through a raw `ModelContext`, bypassing the actor,
        // with genuinely invalid `decisionData`
        let context = ModelContext(container)
        let corruptedCase = DailyCase(localDayKey: "2026-09-06")
        let corruptedRevision = VerdictRevision(
            sequence: 0,
            createdAt: TestCalendar.date(2026, 9, 6, 19, 30),
            decisionData: Data("not json".utf8),
            evidenceData: Data("not json".utf8),
            catalogueVersion: "1.0.0",
            dishOutcome: makeDishOutcome()
        )
        corruptedRevision.dailyCase = corruptedCase
        corruptedCase.revisions.append(corruptedRevision)
        context.insert(corruptedCase)
        try context.save()

        // When every case is fetched
        let cases = try await sut.allCases()

        // Then `allCases()` succeeds, returning exactly the valid day — the corrupted day is
        // silently excluded, not thrown, not leaked through undecoded
        #expect(cases.count == 1)
        #expect(cases.first?.localDayKey == "2026-09-05")
    }

    // MARK: - recentSelections

    @Test("Recent selections are each day's latest recommendation, dated by its evidence")
    func recentSelectionsReadTheLatestRecommendationOfEachDay() async throws {
        // Given 5 September recorded twice — the second run recommends a different dish and
        // carries a runner-up — and 6 September recorded once with a runner-up
        let sut = try makeSUT()
        try await sut.recordRevision(
            makeDraft(
                evidence: makeEvidence(day: 5),
                dishOutcome: PersistedDishOutcome(
                    variantID: "first.run", family: .burgers, alternativeVariantID: nil, alternativeFamily: nil
                )
            )
        )
        let latestFifth = makeEvidence(day: 5, hour: 21, minute: 0)
        try await sut.recordRevision(
            makeDraft(
                evidence: latestFifth,
                dishOutcome: PersistedDishOutcome(
                    variantID: "second.run",
                    family: .pizza,
                    alternativeVariantID: "fifth.runnerUp",
                    alternativeFamily: .tacos
                )
            )
        )
        let sixth = makeEvidence(day: 6)
        try await sut.recordRevision(
            makeDraft(
                evidence: sixth,
                dishOutcome: PersistedDishOutcome(
                    variantID: "sixth.pick",
                    family: .pasta,
                    alternativeVariantID: "sixth.runnerUp",
                    alternativeFamily: .tortilla
                )
            )
        )

        // When the recent selections are read
        let recent = try await sut.recentSelections()

        // Then there is exactly one entry per day: the latest revision's recommendation, dated
        // by the evidence it was evaluated on. An earlier run, a runner-up or a revision-count
        // implementation would each add or swap an entry. `PersistenceActor` stores `createdAt`
        // as the evaluation time, so the evaluatedAt-versus-createdAt choice is pinned in
        // `CaseStoreRecentSelectionsTests`, not here
        #expect(
            Set(recent) == [
                RecentDishSelection(variantID: "second.run", family: .pizza, date: latestFifth.evaluatedAt),
                RecentDishSelection(variantID: "sixth.pick", family: .pasta, date: sixth.evaluatedAt)
            ]
        )
        #expect(recent.count == 2)
    }

    @Test("An empty store has no recent selections")
    func anEmptyStoreHasNoRecentSelections() async throws {
        // Given a store with nothing recorded
        let sut = try makeSUT()

        // When the recent selections are read
        let recent = try await sut.recentSelections()

        // Then there are none
        #expect(recent.isEmpty)
    }
}
