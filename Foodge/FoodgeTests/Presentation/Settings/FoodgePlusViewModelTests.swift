//
//  FoodgePlusViewModelTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 03/12/2026.
//

@testable import Foodge
import Testing

/// What the Foodge+ sheet knows: whether Foodge+ is owned, whether buying is offered, and what
/// Restore found (D168, D177, D178, D179).
@MainActor
@Suite("Foodge+ view model", .tags(.unit), .timeLimit(.minutes(1)))
struct FoodgePlusViewModelTests {
    private func makeSUT(
        provider: FixtureEntitlementProvider = FixtureEntitlementProvider()
    ) -> (sut: FoodgePlusViewModel, provider: FixtureEntitlementProvider) {
        (FoodgePlusViewModel(entitlements: provider), provider)
    }

    // MARK: Observing

    @Test("An update granting Foodge+ is shown without reloading current()", .tags(.critical))
    func updateGrantsPlusWithoutReload() async {
        // Given current() keeps answering free for the whole test
        let (sut, provider) = makeSUT()
        #expect(!sut.ownsPlus)

        // When an update with every feature arrives and the stream ends
        let observing = Task { await sut.observe() }
        await provider.waitUntilSubscribed()
        await provider.push(.foodgePlus)
        await provider.finish()
        await observing.value

        // Then — oracle: current() was free, so only the update can have set this
        #expect(sut.ownsPlus)
    }

    @Test("A refund update removes Foodge+ (D168)", .tags(.critical))
    func refundUpdateRemovesPlus() async {
        // Given Foodge+ is owned when observing starts
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(current: .foodgePlus))

        // When an update without it arrives and the stream ends
        let observing = Task { await sut.observe() }
        await provider.waitUntilSubscribed()
        await provider.push(.free)
        await provider.finish()
        await observing.value

        // Then — oracle: the initial read said owned, so only the update can have cleared it
        #expect(!sut.ownsPlus)
    }

    @Test("An update that lands during the first read is not lost")
    func updateDuringFirstReadIsKept() async {
        // Given the first current() read answers free and is held in flight
        let (sut, provider) = makeSUT()
        await provider.holdNextCurrent()

        // When an update with Foodge+ arrives while that read is still suspended
        let observing = Task { await sut.observe() }
        await provider.waitUntilCurrentIsHeld()
        await provider.push(.foodgePlus)
        await provider.releaseHeldCurrent()
        await provider.finish()
        await observing.value

        // Then — oracle: the provider drops a push nobody has subscribed to, so only a view model
        // that subscribed before reading can have received it
        #expect(sut.ownsPlus)
    }

    @Test("The initial current() read is applied")
    func initialReadIsApplied() async {
        // Given Foodge+ is already owned and no update ever arrives
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(current: .foodgePlus))

        // When
        let observing = Task { await sut.observe() }
        await provider.waitUntilSubscribed()
        await provider.finish()
        await observing.value

        // Then
        #expect(sut.ownsPlus)
    }

    @Test("Owning only some features is not owning Foodge+")
    func partialOwnershipIsNotPlus() async throws {
        // Given an update carrying all features but one
        let (sut, provider) = makeSUT()
        let partial = Set(FoodgeFeature.allCases.dropFirst())
        try #require(partial.count == FoodgeFeature.allCases.count - 1)

        // When
        let observing = Task { await sut.observe() }
        await provider.waitUntilSubscribed()
        await provider.push(Entitlements(features: partial, bribes: []))
        await provider.finish()
        await observing.value

        // Then
        #expect(!sut.ownsPlus)
    }

    // MARK: Offering purchases

    @Test("A demonstration offers no purchase or Restore action", .tags(.critical))
    func demonstrationOffersNoPurchases() {
        // Given the real demonstration provider
        let sut = FoodgePlusViewModel(entitlements: DemonstrationEntitlements())

        // Then — oracle: the product rule (D177), not the provider's own flag read back
        #expect(!sut.offersPurchases)
    }

    @Test("A live-shaped provider offers purchases")
    func liveShapedProviderOffersPurchases() {
        // Given
        let (sut, _) = makeSUT(provider: FixtureEntitlementProvider(offersPurchases: true))

        // Then
        #expect(sut.offersPurchases)
    }

    // MARK: Restore

    @Test("Restore that finds Foodge+ reports it and owns it", .tags(.critical))
    func restoreFindsPlus() async {
        // Given current() is free until the restore succeeds, then owns Foodge+
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(currentAfterRestore: .foodgePlus))

        // When
        await sut.restore()

        // Then
        #expect(sut.restoreState == .restored(ownsPlus: true))
        #expect(sut.ownsPlus)
        #expect(await provider.restoreCount == 1)
    }

    @Test("Restore that finds nothing says so and owns nothing (D179)", .tags(.critical))
    func restoreFindsNothing() async {
        // Given a successful sync that leaves current() free
        let (sut, provider) = makeSUT()

        // When
        await sut.restore()

        // Then
        #expect(sut.restoreState == .restored(ownsPlus: false))
        #expect(!sut.ownsPlus)
        #expect(await provider.restoreCount == 1)
    }

    @Test("A second Restore while one is running does nothing, and the first shows as restoring")
    func restoreIsNotReentered() async {
        // Given a sync that stays in flight until released
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(currentAfterRestore: .foodgePlus))
        await provider.holdRestore()

        // When Restore is tapped twice before the first sync answers
        let first = Task { await sut.restore() }
        await provider.waitUntilRestoreIsHeld()
        let restoringWhileHeld = sut.restoreState
        await sut.restore()
        await provider.releaseRestore()
        await first.value

        // Then the App Store was asked once, and the first tap's progress was visible meanwhile
        #expect(restoringWhileHeld == .restoring)
        #expect(await provider.restoreCount == 1)
        #expect(sut.restoreState == .restored(ownsPlus: true))
    }

    @Test("An update that lands while Restore reads ownership is not overwritten by that read", .tags(.critical))
    func restoreReadNeverOverwritesANewerUpdate() async {
        // Given observing has started and made its first read, and the sync will leave current() free
        let (sut, provider) = makeSUT()
        let observing = Task { await sut.observe() }
        await provider.waitUntilCurrentReads(1)

        // When Restore's read of free is held, and meanwhile an update grants Foodge+
        await provider.holdNextCurrent()
        let restoring = Task { await sut.restore() }
        await provider.waitUntilCurrentIsHeld()
        await provider.push(.foodgePlus)
        await provider.finish()
        await observing.value
        await provider.releaseHeldCurrent()
        await restoring.value

        // Then — oracle: the update arrived after Restore's read began, so it is the newer value
        #expect(sut.ownsPlus)
        #expect(sut.restoreState == .restored(ownsPlus: true))
    }

    @Test("Clearing a finished Restore's result returns to idle")
    func clearingAFinishedResultReturnsToIdle() async {
        // Given a Restore that failed and is showing its message
        let (sut, _) = makeSUT(provider: FixtureEntitlementProvider(restoreError: FoodgeError.restoreFailed))
        await sut.restore()
        #expect(sut.restoreState == .failed(.restoreFailed))

        // When the screen showing it closes
        sut.clearRestoreResult()

        // Then a later visit starts with no old answer on screen
        #expect(sut.restoreState == .idle)
    }

    @Test("Clearing never hides a Restore that is still running")
    func clearingLeavesARunningRestoreAlone() async {
        // Given a sync in flight
        let (sut, provider) = makeSUT()
        await provider.holdRestore()
        let restoring = Task { await sut.restore() }
        await provider.waitUntilRestoreIsHeld()

        // When the screen closes mid-sync
        sut.clearRestoreResult()
        let stateAfterClear = sut.restoreState
        await provider.releaseRestore()
        await restoring.value

        // Then the progress stays, and the answer still arrives
        #expect(stateAfterClear == .restoring)
        #expect(sut.restoreState == .restored(ownsPlus: false))
    }

    @Test("A failed restore reports restoreFailed and claims nothing", .tags(.critical))
    func restoreFailureClaimsNothing() async {
        // Given a provider that fails, and would own Foodge+ if the sync had succeeded
        let (sut, _) = makeSUT(provider: FixtureEntitlementProvider(
            restoreError: FoodgeError.restoreFailed,
            currentAfterRestore: .foodgePlus
        ))

        // When
        await sut.restore()

        // Then
        #expect(sut.restoreState == .failed(.restoreFailed))
        #expect(!sut.ownsPlus)
    }

    @Test("A foreign error becomes restoreFailed and does not leak")
    func foreignErrorBecomesRestoreFailed() async {
        // Given an error that is none of Foodge's own
        let (sut, _) = makeSUT(provider: FixtureEntitlementProvider(
            restoreError: FixtureFailure(),
            currentAfterRestore: .foodgePlus
        ))

        // When
        await sut.restore()

        // Then
        #expect(sut.restoreState == .failed(.restoreFailed))
        #expect(!sut.ownsPlus)
    }

    @Test("A cancelled restore returns to idle with no error")
    func cancelledRestoreReturnsToIdle() async {
        // Given
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(
            restoreError: FoodgeError.restoreCancelled,
            currentAfterRestore: .foodgePlus
        ))

        // When
        await sut.restore()

        // Then — the provider was reached, so idle is not just "never ran"
        #expect(await provider.restoreCount == 1)
        #expect(sut.restoreState == .idle)
        #expect(!sut.ownsPlus)
    }
}
