//
//  TodayViewModelPlantBasedPackTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 19/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// What Today does with the plant-based pack: free by default (D199), an owner gets pack dishes,
/// and a refund returns exactly the free pick (D168, D198).
///
/// The verdict is driven through the self-report path (`noHealthData` + "more" = Treat), so the
/// day's category does not depend on the snapshot's window and only the clock's date moves.
@Suite("Today view model, plant-based pack", .tags(.unit, .critical))
@MainActor
struct TodayViewModelPlantBasedPackTests {
    private static let packIDs: Set<String> = [
        "dish.burgers.lentil", "dish.pizza.marinara", "dish.tacos.mushroom",
        "dish.riceBowls.chickpea", "dish.tortilla.eggFree", "dish.pasta.garlicMushroom"
    ]

    private struct SUT {
        let viewModel: TodayViewModel
        let caseStore: PackFixtureCaseStore
    }

    private func makeSUT(on clock: FixedClock) -> SUT {
        let caseStore = PackFixtureCaseStore()
        return SUT(
            viewModel: TodayViewModel(
                evidence: PackFixtureEvidenceProvider(snapshot: SyntheticScenarios.noHealthData.snapshot),
                preferences: PackFixturePreferencesStore(),
                caseStore: caseStore,
                clock: clock,
                narrator: PackSilentNarrator()
            ),
            caseStore: caseStore
        )
    }

    /// A clock on the first of the next 33 evenings on which an owner's Treat pick is a pack dish.
    /// The scan only *locates* the date; every assertion below is against the hand-written id set.
    private func clockWherePackDishWinsTreat() throws -> FixedClock {
        let calendar = SyntheticScenarios.calendar
        for offset in 0 ..< 33 {
            let now = try #require(calendar.date(byAdding: .day, value: offset, to: SyntheticScenarios.evaluationDate))
            let result = DishSelection.select(
                from: DishCatalogue.allEntries,
                ownedPacks: [.plantBased],
                request: DishSelectionRequest(category: .treat, constraints: .unrestricted),
                on: now,
                calendar: calendar
            )
            if result?.recommendation.pack != nil {
                return FixedClock(now: now, calendar: calendar)
            }
        }
        throw PackFixtureFailure.noPackNightFound
    }

    private func recordedOutcome(of sut: SUT, index: Int = 0) async throws -> PersistedDishOutcome {
        await sut.viewModel.submitSelfReport(.more)
        let drafts = await sut.caseStore.recordedDrafts
        return try #require(drafts.indices.contains(index) ? drafts[index].dishOutcome : nil)
    }

    @Test("An owner is recommended a pack dish on a night its slot ranks first", .tags(.critical))
    func anOwnerGetsAPackDish() async throws {
        // Given a night where the pack dish ranks first, and a person who owns the pack
        let clock = try clockWherePackDishWinsTreat()
        let sut = makeSUT(on: clock)
        sut.viewModel.setOwnedPacks([.plantBased])

        // When the verdict is requested and Treat is reported
        await sut.viewModel.requestVerdict()
        let outcome = try await recordedOutcome(of: sut)

        // Then the recorded dish is one of the six approved pack dishes. Catches: setOwnedPacks
        // storing nothing, or finish() still passing the base entries (modulus 27, no pack)
        #expect(Self.packIDs.contains(outcome.variantID), Comment(rawValue: outcome.variantID))
    }

    @Test("A view model never told about packs does not hand out a pack dish (D199)", .tags(.critical))
    func freeByDefault() async throws {
        // Given the same night, and a view model on which setOwnedPacks was never called
        let clock = try clockWherePackDishWinsTreat()
        let sut = makeSUT(on: clock)

        // When the verdict is requested
        await sut.viewModel.requestVerdict()
        let outcome = try await recordedOutcome(of: sut)

        // Then neither the recommendation nor the alternative is a pack dish. Catches: a default
        // of "owns everything", or a finish() that ignores ownership
        #expect(!Self.packIDs.contains(outcome.variantID), Comment(rawValue: outcome.variantID))
        if let alternative = outcome.alternativeVariantID {
            #expect(!Self.packIDs.contains(alternative), Comment(rawValue: alternative))
        }
    }

    @Test("After a refund the next pick equals the pick of someone who never owned the pack", .tags(.critical))
    func refundReturnsTheFreePick() async throws {
        // Given the pack night, a never-owning baseline, and an owner who got the pack dish
        let clock = try clockWherePackDishWinsTreat()
        let baseline = makeSUT(on: clock)
        await baseline.viewModel.requestVerdict()
        let freeOutcome = try await recordedOutcome(of: baseline)

        let sut = makeSUT(on: clock)
        sut.viewModel.setOwnedPacks([.plantBased])
        await sut.viewModel.requestVerdict()
        let ownedOutcome = try await recordedOutcome(of: sut)
        try #require(Self.packIDs.contains(ownedOutcome.variantID))

        // When the entitlement is refunded and a new verdict is requested on the same inputs
        sut.viewModel.setOwnedPacks([])
        await sut.viewModel.requestVerdict()
        let refundedOutcome = try await recordedOutcome(of: sut, index: 1)

        // Then it is exactly the free pick. Catches: ownership latching on after a refund, and a
        // refund that changes rotation (base picks moving on a refund, D198)
        #expect(refundedOutcome == freeOutcome)
        #expect(!Self.packIDs.contains(refundedOutcome.variantID))
    }
}

// MARK: - Fixtures

private enum PackFixtureFailure: Error {
    case noPackNightFound
}

private struct PackSilentNarrator: VerdictNarrator {
    func flourish(for _: VerdictDecision, dishName _: String) async -> String? {
        nil
    }
}

private actor PackFixtureEvidenceProvider: HealthEvidenceProvider {
    private let snapshotValue: EvidenceSnapshot

    init(snapshot: EvidenceSnapshot) {
        snapshotValue = snapshot
    }

    func snapshot(
        at _: Date,
        calendar _: Calendar,
        context _: DailyContext,
        constraints _: DietaryConstraints
    ) async throws -> EvidenceSnapshot {
        snapshotValue
    }
}

private actor PackFixturePreferencesStore: PreferencesStore {
    func savePreferences(_: PreferencesDraft) async throws {}

    func preferences() async throws -> PreferencesDraft? {
        PreferencesDraft()
    }
}

/// Keeps every recorded revision, and reports no earlier history, so recency never steers a pick.
private actor PackFixtureCaseStore: CaseStore {
    private(set) var recordedDrafts: [NewRevisionDraft] = []

    func savedCase(matching _: EvidenceSnapshot) async throws -> SavedCase? {
        nil
    }

    @discardableResult
    func recordRevision(_ draft: NewRevisionDraft) async throws -> SavedRevision {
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
        throw FoodgeError.revisionNotFound
    }

    func allCases() async throws -> [SavedCase] {
        []
    }
}
