//
//  FoodgePlusViewModelTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 03/12/2026.
//

@testable import Foodge
import Foundation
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

    // MARK: Bribe jar

    private func makeRevision(evaluatedAt: Date, timeZoneIdentifier: String = "Europe/Madrid") -> SavedRevision {
        SavedRevision(
            id: UUID(),
            sequence: 0,
            createdAt: evaluatedAt,
            decision: VerdictDecision(
                category: .balanced,
                basis: .provisional,
                reasonCodes: [.checkInSkipped],
                isProvisional: true,
                ruleVersion: "1.0.0"
            ),
            evidence: EvidenceSnapshot(
                evaluatedAt: evaluatedAt,
                timeZoneIdentifier: timeZoneIdentifier,
                today: .empty,
                availability: .readable(missing: [])
            ),
            catalogueVersion: "1.0.0",
            dishOutcome: PersistedDishOutcome(
                variantID: "a", family: .pasta, alternativeVariantID: nil, alternativeFamily: nil
            ),
            narrationText: nil
        )
    }

    /// Runs observing to the end of a stream carrying `updates` after the initial read.
    private func observe(
        _ sut: FoodgePlusViewModel,
        provider: FixtureEntitlementProvider,
        pushing updates: [Entitlements]
    ) async {
        let observing = Task { await sut.observe() }
        await provider.waitUntilSubscribed()
        for update in updates {
            await provider.push(update)
        }
        await provider.finish()
        await observing.value
    }

    @Test("A Restore that finds a bribe shows it on its day")
    func restoreAppliesBribes() async {
        // Given current() has no bribes until the restore succeeds, then a small bribe on the revision's day
        let revision = makeRevision(evaluatedAt: TestCalendar.date(2026, 11, 20, 19))
        let bribe = BribeRecord(localDayKey: "2026-11-20", tier: .small)
        let (sut, _) = makeSUT(
            provider: FixtureEntitlementProvider(currentAfterRestore: Entitlements(features: [], bribes: [bribe]))
        )

        // When
        await sut.restore()

        // Then — oracle: nothing was pushed and the initial read was never made, so only the read
        // after the sync can have set this. Wrong implementation: Restore updates ownership only.
        #expect(sut.bribes == [bribe])
        #expect(sut.bribeTier(for: revision) == .small)
    }

    @Test("Bribes arrive with an update, and the revision's day picks up its tier", .tags(.critical))
    func bribesFollowAnUpdate() async {
        // Given a revision decided on 20 Nov and a provider whose current() has no bribes
        let (sut, provider) = makeSUT()
        let revision = makeRevision(evaluatedAt: TestCalendar.date(2026, 11, 20, 19))
        #expect(sut.bribeTier(for: revision) == nil)

        // When an update with a medium bribe bought that day arrives
        let bribe = BribeRecord(localDayKey: "2026-11-20", tier: .medium)
        await observe(sut, provider: provider, pushing: [Entitlements(features: [], bribes: [bribe])])

        // Then — oracle: current() was empty, so only the update can have set it. Wrong
        // implementation: `apply` copies `features` and drops `bribes`
        #expect(sut.bribes == [bribe])
        #expect(sut.bribeTier(for: revision) == .medium)
    }

    @Test("The initial read's bribes are applied too")
    func initialReadBribesApplied() async {
        // Given current() already carries a bribe and no update ever arrives
        let bribe = BribeRecord(localDayKey: "2026-11-20", tier: .large)
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(
            current: Entitlements(features: [], bribes: [bribe])
        ))

        // When
        await observe(sut, provider: provider, pushing: [])

        // Then — wrong implementation: only the update path sets bribes
        #expect(sut.bribes == [bribe])
    }

    @Test("A refund update that removes the bribes drops the tier to nil", .tags(.critical))
    func refundDropsTheTier() async {
        // Given a bribe bought on the revision's day, present when observing starts
        let bribe = BribeRecord(localDayKey: "2026-11-20", tier: .large)
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(
            current: Entitlements(features: [], bribes: [bribe])
        ))
        let revision = makeRevision(evaluatedAt: TestCalendar.date(2026, 11, 20, 19))

        // When the refund arrives as an update without it
        await observe(sut, provider: provider, pushing: [.free])

        // Then — oracle: the initial read said large, so only the update can have cleared it.
        // Wrong implementation: bribes are only ever appended, or never replaced
        #expect(sut.bribes.isEmpty)
        #expect(sut.bribeTier(for: revision) == nil)
    }

    @Test("The tier is looked up by the revision's own local day and ignores other days")
    func tierMatchesTheRevisionDay() async {
        // Given a large bribe yesterday and a small one today
        let (sut, provider) = makeSUT()
        let yesterdays = BribeRecord(localDayKey: "2026-11-19", tier: .large)
        let todays = BribeRecord(localDayKey: "2026-11-20", tier: .small)
        let bribes = [yesterdays, todays]
        await observe(sut, provider: provider, pushing: [Entitlements(features: [], bribes: bribes)])

        // When asked about a revision on each of three days
        let today = makeRevision(evaluatedAt: TestCalendar.date(2026, 11, 20, 19))
        let yesterday = makeRevision(evaluatedAt: TestCalendar.date(2026, 11, 19, 19))
        let tomorrow = makeRevision(evaluatedAt: TestCalendar.date(2026, 11, 21, 19))

        // Then — wrong implementation: returns the biggest tier overall, or the latest bribe
        #expect(sut.bribeTier(for: today) == .small)
        #expect(sut.bribeTier(for: yesterday) == .large)
        #expect(sut.bribeTier(for: tomorrow) == nil)
    }

    @Test("A revision recorded in another zone is matched on that zone's day")
    func tierUsesTheRevisionZone() async {
        // Given a bribe keyed to 15 June and a revision decided at 23:30 UTC on the 14th, which is
        // the 15th in Madrid but the 14th in Los Angeles
        let (sut, provider) = makeSUT()
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let instant = TestCalendar.date(2026, 6, 14, 23, 30, calendar: utc)
        let bribe = BribeRecord(localDayKey: "2026-06-15", tier: .medium)
        await observe(sut, provider: provider, pushing: [Entitlements(features: [], bribes: [bribe])])

        // Then — wrong implementation: keys the revision in the device's zone
        let madrid = makeRevision(evaluatedAt: instant, timeZoneIdentifier: "Europe/Madrid")
        let losAngeles = makeRevision(evaluatedAt: instant, timeZoneIdentifier: "America/Los_Angeles")
        #expect(sut.bribeTier(for: madrid) == .medium)
        #expect(sut.bribeTier(for: losAngeles) == nil)
    }

    @Test("The bribe jar is not offered in a demonstration, even with a revision", .tags(.critical))
    func jarHiddenInDemonstration() {
        // Given a provider that does not offer purchases
        let (sut, _) = makeSUT(provider: FixtureEntitlementProvider(offersPurchases: false))
        let revision = makeRevision(evaluatedAt: TestCalendar.date(2026, 11, 20, 19))

        // Then — wrong implementation: checks only for a revision
        #expect(!sut.showsBribeJar(for: revision))
    }

    @Test("The bribe jar is not offered when there is no revision to bribe over")
    func jarHiddenWithoutARevision() {
        // Given a provider that does offer purchases
        let (sut, _) = makeSUT(provider: FixtureEntitlementProvider(offersPurchases: true))

        // Then — wrong implementation: checks only offersPurchases
        #expect(!sut.showsBribeJar(for: nil))
    }

    @Test("The bribe jar is offered with a revision and purchases")
    func jarShownWithRevisionAndPurchases() {
        // Given
        let (sut, _) = makeSUT(provider: FixtureEntitlementProvider(offersPurchases: true))
        let revision = makeRevision(evaluatedAt: TestCalendar.date(2026, 11, 20, 19))

        // Then — wrong implementation: always false, or gated on ownsPlus (which is false here)
        #expect(!sut.ownsPlus)
        #expect(sut.showsBribeJar(for: revision))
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

    // MARK: Purchases started from a StoreKit view (D189)

    @Test("A completed purchase is processed once and its value is shown without any update", .tags(.critical))
    func completedPurchaseIsProcessedAndShown() async {
        // Given current() is free until unfinished transactions are processed, and nothing is pushed
        let bribe = BribeRecord(localDayKey: "2026-11-20", tier: .small)
        let owned = Entitlements(features: Set(FoodgeFeature.allCases), bribes: [bribe])
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(currentAfterPurchase: owned))

        // When
        await sut.purchaseFinished(.completed)

        // Then — oracle: no observe() and no push, so only the read after processing can have set this
        #expect(await provider.processUnfinishedCount == 1)
        #expect(sut.ownsPlus)
        #expect(sut.bribes == [bribe])
        #expect(!sut.isShowingPurchaseFailure)
    }

    @Test("A pending purchase is processed once and shows no failure")
    func pendingPurchaseIsProcessed() async {
        // Given
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(currentAfterPurchase: .foodgePlus))

        // When
        await sut.purchaseFinished(.pending)

        // Then
        #expect(await provider.processUnfinishedCount == 1)
        #expect(!sut.isShowingPurchaseFailure)
        #expect(sut.ownsPlus)
    }

    @Test("A cancelled purchase does nothing: no processing, no failure, state unchanged")
    func cancelledPurchaseDoesNothing() async {
        // Given a provider that would own Foodge+ if anything were processed
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(currentAfterPurchase: .foodgePlus))

        // When
        await sut.purchaseFinished(.cancelled)

        // Then — wrong implementation: treats a back-out as a completion or a failure
        #expect(await provider.processUnfinishedCount == 0)
        #expect(await provider.currentReadCount == 0)
        #expect(!sut.isShowingPurchaseFailure)
        #expect(!sut.ownsPlus)
    }

    @Test("A failed purchase raises the failure flag and processes nothing", .tags(.critical))
    func failedPurchaseRaisesTheFlag() async {
        // Given
        let (sut, provider) = makeSUT(provider: FixtureEntitlementProvider(currentAfterPurchase: .foodgePlus))
        #expect(!sut.isShowingPurchaseFailure)

        // When
        await sut.purchaseFinished(.failed)

        // Then
        #expect(sut.isShowingPurchaseFailure)
        #expect(await provider.processUnfinishedCount == 0)
        #expect(!sut.ownsPlus)
    }

    @Test("An update that lands while the post-purchase read is in flight is not overwritten", .tags(.critical))
    func purchaseReadNeverOverwritesANewerUpdate() async {
        // Given observing has made its first read, and processing leaves current() free
        let (sut, provider) = makeSUT()
        let observing = Task { await sut.observe() }
        await provider.waitUntilCurrentReads(1)

        // When the post-purchase read of free is held, and meanwhile an update grants Foodge+
        await provider.holdNextCurrent()
        let purchasing = Task { await sut.purchaseFinished(.completed) }
        await provider.waitUntilCurrentIsHeld()
        await provider.push(.foodgePlus)
        await provider.finish()
        await observing.value
        await provider.releaseHeldCurrent()
        await purchasing.value

        // Then — oracle: the update arrived after the read began, so it is the newer value
        #expect(sut.ownsPlus)
    }

    @Test("A completed purchase reported from a cancelled task applies nothing", .tags(.critical))
    func cancelledCallerAppliesNothing() async {
        // Given a provider that would own Foodge+ and a bribe once unfinished transactions are processed
        let bribe = BribeRecord(localDayKey: "2026-11-20", tier: .small)
        let owned = Entitlements(features: Set(FoodgeFeature.allCases), bribes: [bribe])
        let (sut, _) = makeSUT(provider: FixtureEntitlementProvider(currentAfterPurchase: owned))

        // When the caller is already cancelled when it reports the purchase. The task is cancelled
        // right after creation; the loop waits until the cancel is visible, then calls in.
        let caller = Task {
            while !Task.isCancelled {
                await Task.yield()
            }
            await sut.purchaseFinished(.completed)
        }
        caller.cancel()
        await caller.value

        // Then — a read made under cancellation could be truncated, so it is not applied. Wrong
        // implementation: applies whatever it read. (Whether processing still ran is not pinned.)
        #expect(!sut.ownsPlus)
        #expect(sut.bribes.isEmpty)
    }
}
