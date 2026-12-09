//
//  StoreKitEntitlementServiceTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 01/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// What the entitlement service derives from a transaction source and what its listener does with
/// each update. The oracle is the scripted source and the literal product IDs: nothing here asks
/// the service what it thinks it should have granted.
///
/// A broadcast that never arrives would hang a test forever, so the whole suite carries a time
/// limit: a service that forgets to yield fails instead of stalling the run.
@Suite("StoreKit entitlement service", .tags(.unit), .timeLimit(.minutes(1)))
struct StoreKitEntitlementServiceTests {
    private let allFeatures = Set(FoodgeFeature.allCases)

    private func makeSUT(
        current: [PurchaseRecord] = [],
        history: [PurchaseRecord] = [],
        unfinished: [PurchaseRecord] = [],
        calendar: Calendar = TestCalendar.madrid
    ) -> (sut: StoreKitEntitlementService, source: FixtureTransactionSource, counter: FinishCounter) {
        let source = FixtureTransactionSource(current: current, history: history, unfinished: unfinished)
        let sut = StoreKitEntitlementService(source: source, calendar: calendar)
        return (sut, source, FinishCounter())
    }

    private func record(
        _ id: String,
        _ productID: String,
        date: Date = TestCalendar.date(2026, 11, 1, 12),
        revoked: Bool = false,
        verified: Bool = true,
        counter: FinishCounter
    ) -> PurchaseRecord {
        FixtureTransactionSource.record(
            id: id,
            productID: productID,
            purchaseDate: date,
            revocationDate: revoked ? date.addingTimeInterval(3600) : nil,
            isVerified: verified,
            counter: counter
        )
    }

    /// Reads broadcasts until `condition` holds, returning the value that satisfied it. Only the
    /// stream is awaited, never a clock.
    private func nextBroadcast(
        _ stream: AsyncStream<Entitlements>,
        until condition: @Sendable (Entitlements) async -> Bool = { _ in true }
    ) async -> Entitlements? {
        for await value in stream {
            if await condition(value) { return value }
        }
        return nil
    }

    // MARK: - Features

    @Test("A verified, unrevoked Foodge+ purchase owns every feature", .tags(.critical))
    func verifiedPlusOwnsEveryFeature() async {
        // Given
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(current: [record("plus", StoreProductID.plus, counter: counter)])

        // When
        let entitlements = await sut.current()

        // Then
        #expect(entitlements.features == allFeatures)
        for feature in FoodgeFeature.allCases {
            #expect(entitlements.owns(feature))
        }
    }

    @Test("A revoked Foodge+ purchase owns nothing", .tags(.critical))
    func revokedPlusOwnsNothing() async {
        // Given a plus record that carries a revocation date
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(current: [record("plus", StoreProductID.plus, revoked: true, counter: counter)])

        // When / Then — wrong implementation: checks only the product ID
        let entitlements = await sut.current()
        #expect(entitlements.features.isEmpty)
        #expect(entitlements == Entitlements.free)
    }

    @Test("An unverified Foodge+ purchase owns nothing", .tags(.critical))
    func unverifiedPlusOwnsNothing() async {
        // Given — wrong implementation: trusts an unverified transaction
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(current: [record("plus", StoreProductID.plus, verified: false, counter: counter)])

        // When
        let entitlements = await sut.current()

        // Then
        #expect(entitlements.features.isEmpty)
    }

    @Test("A record for some other product does not unlock Foodge+")
    func otherProductDoesNotUnlock() async {
        // Given — wrong implementation: any verified current entitlement unlocks everything
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(current: [record("x", "com.example.other", counter: counter)])

        // When / Then
        #expect(await sut.current().features.isEmpty)
    }

    @Test("With nothing purchased the entitlements are the free value")
    func nothingPurchasedIsFree() async {
        // Given
        let (sut, _, _) = makeSUT()

        // Then
        #expect(await sut.current() == Entitlements.free)
    }

    @Test("Entitlements are re-read from the source on every call, never cached")
    func currentIsNotCached() async {
        // Given a free service that is read once
        let (sut, source, counter) = makeSUT()
        #expect(await sut.current().features.isEmpty)

        // When the source starts reporting a purchase
        await source.setCurrent([record("plus", StoreProductID.plus, counter: counter)])

        // Then — wrong implementation: caches the first derivation
        #expect(await sut.current().features == allFeatures)
    }

    // MARK: - Bribes

    @Test("Bribes carry their tier and the local day of purchase, on the daylight-saving day")
    func bribesMapToTierAndLocalDay() async {
        // Given a small bribe bought at 00:30 local on the day Spain springs forward
        let counter = FinishCounter()
        let purchase = TestCalendar.date(2026, 3, 29, 0, 30)
        let (sut, _, _) = makeSUT(history: [record("t", StoreProductID.bribeSmall, date: purchase, counter: counter)])

        // When
        let bribes = await sut.current().bribes

        // Then the key is the local day (oracle: a literal string), not the UTC day or the instant —
        // wrong implementation: keys by UTC, which gives "2026-03-28"
        #expect(bribes == [BribeRecord(localDayKey: "2026-03-29", tier: .small)])
    }

    @Test("The injected calendar decides the bribe's day")
    func bribeDayUsesTheInjectedCalendar() async throws {
        // Given the same instant, 00:30 in Madrid, which is still the 28th in UTC
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = try #require(TimeZone(identifier: "UTC"))
        let counter = FinishCounter()
        let purchase = TestCalendar.date(2026, 3, 29, 0, 30)
        let (sut, _, _) = makeSUT(
            history: [record("t", StoreProductID.bribeLarge, date: purchase, counter: counter)],
            calendar: utc
        )

        // Then — wrong implementation: always uses Calendar.current or a fixed Madrid calendar
        #expect(await sut.current().bribes == [BribeRecord(localDayKey: "2026-03-28", tier: .large)])
    }

    @Test("Every bribe product maps to its own tier", arguments: [
        (StoreProductID.bribeSmall, BribeTier.small),
        (StoreProductID.bribeMedium, BribeTier.medium),
        (StoreProductID.bribeLarge, BribeTier.large)
    ])
    func eachBribeProductMapsToItsTier(productID: String, tier: BribeTier) async {
        // Given
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(history: [record("t", productID, counter: counter)])

        // Then
        #expect(await sut.current().bribes.map(\.tier) == [tier])
    }

    @Test("A revoked bribe is excluded", .tags(.critical))
    func revokedBribeIsExcluded() async {
        // Given one revoked and one live bribe — wrong implementation: ignores revocationDate
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(history: [
            record("a", StoreProductID.bribeLarge, date: TestCalendar.date(2026, 10, 1, 9), revoked: true, counter: counter),
            record("b", StoreProductID.bribeSmall, date: TestCalendar.date(2026, 10, 2, 9), counter: counter)
        ])

        // Then only the live bribe remains
        #expect(await sut.current().bribes == [BribeRecord(localDayKey: "2026-10-02", tier: .small)])
    }

    @Test("An unverified bribe is excluded", .tags(.critical))
    func unverifiedBribeIsExcluded() async {
        // Given — wrong implementation: ignores isVerified
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(history: [record("a", StoreProductID.bribeMedium, verified: false, counter: counter)])

        // Then
        #expect(await sut.current().bribes.isEmpty)
    }

    @Test("A bribe with an unknown product ID is ignored")
    func unknownBribeIsIgnored() async {
        // Given — wrong implementation: maps unknown IDs to a default tier
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(history: [
            record("a", "com.arclabs.foodge.tip.huge", counter: counter),
            record("b", StoreProductID.plus, counter: counter)
        ])

        // Then neither the unknown bribe nor the non-bribe product appears as a bribe
        #expect(await sut.current().bribes.isEmpty)
    }

    @Test("Bribes are ordered by purchase date, oldest first")
    func bribesAreOrderedOldestFirst() async {
        // Given a history delivered newest first
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(history: [
            record("c", StoreProductID.bribeLarge, date: TestCalendar.date(2026, 11, 20, 9), counter: counter),
            record("a", StoreProductID.bribeSmall, date: TestCalendar.date(2026, 10, 1, 9), counter: counter),
            record("b", StoreProductID.bribeMedium, date: TestCalendar.date(2026, 10, 15, 9), counter: counter)
        ])

        // Then — wrong implementation: preserves source order
        #expect(await sut.current().bribes.map(\.tier) == [.small, .medium, .large])
    }

    @Test("Bribes never unlock features")
    func bribesDoNotUnlockFeatures() async {
        // Given only a bribe in history
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(history: [record("a", StoreProductID.bribeSmall, counter: counter)])

        // Then — wrong implementation: derives features from any purchase
        #expect(await sut.current().features.isEmpty)
    }

    // MARK: - Listener

    @Test("A verified update is finished exactly once and then broadcast", .tags(.critical, .integration))
    func verifiedUpdateIsFinishedOnce() async {
        // Given a listening service with one subscriber
        let (sut, source, counter) = makeSUT()
        let stream = await sut.updates()
        await sut.startListening()
        let purchase = record("p", StoreProductID.plus, counter: counter)
        await source.setCurrent([purchase])

        // When the purchase arrives
        await source.push(purchase)
        let value = await nextBroadcast(stream)

        // Then the broadcast reflects the purchase and finish ran once (wrong implementation:
        // never finishes. A second finish after the broadcast would race this read, so that
        // variant is not reliably caught here)
        #expect(value?.features == allFeatures)
        #expect(await counter.count(for: "p") == 1)
        await sut.stopListening()
    }

    @Test("An unverified update is never finished", .tags(.critical, .integration))
    func unverifiedUpdateIsNeverFinished() async {
        // Given a listening service, an unverified update, then a verified sentinel behind it
        let (sut, source, counter) = makeSUT()
        let stream = await sut.updates()
        await sut.startListening()
        await source.push(record("bad", StoreProductID.plus, verified: false, counter: counter))
        await source.push(record("sentinel", StoreProductID.bribeSmall, counter: counter))

        // When both have been handled (updates are processed in order, so the sentinel's finish
        // proves the unverified one has already been seen)
        _ = await nextBroadcast(stream) { _ in await counter.count(for: "sentinel") == 1 }

        // Then — wrong implementation: finishes every transaction it receives (D171)
        #expect(await counter.count(for: "bad") == 0)
        await sut.stopListening()
    }

    @Test("A revoked verified update is finished and the broadcast drops the features", .tags(.critical, .integration))
    func revokedUpdateIsFinishedAndLocks() async {
        // Given an owner of Foodge+ with a subscriber
        let counter = FinishCounter()
        let owned = record("plus", StoreProductID.plus, counter: counter)
        let (sut, source, _) = makeSUT(current: [owned])
        let stream = await sut.updates()
        await sut.startListening()
        #expect(await sut.current().features == allFeatures)

        // When the purchase is refunded: StoreKit stops listing it and delivers the revoked copy
        let refunded = record("refund", StoreProductID.plus, revoked: true, counter: counter)
        await source.setCurrent([refunded])
        await source.push(refunded)
        let value = await nextBroadcast(stream)

        // Then the revoked transaction is finished once and the broadcast no longer owns anything
        // (wrong implementation: skips finish for revoked records, or does not re-derive)
        #expect(await counter.count(for: "refund") == 1)
        #expect(value?.features.isEmpty == true)
        await sut.stopListening()
    }

    @Test("Every live subscriber receives the broadcast", .tags(.integration))
    func twoSubscribersBothReceive() async {
        // Given two subscribers
        let (sut, source, counter) = makeSUT()
        let first = await sut.updates()
        let second = await sut.updates()
        await sut.startListening()
        let purchase = record("p", StoreProductID.plus, counter: counter)
        await source.setCurrent([purchase])

        // When one update is handled
        await source.push(purchase)

        // Then — wrong implementation: a single shared stream, where one consumer steals the value
        let firstValue = await nextBroadcast(first)
        let secondValue = await nextBroadcast(second)
        #expect(firstValue?.features == allFeatures)
        #expect(secondValue?.features == allFeatures)
        await sut.stopListening()
    }

    @Test("Calling startListening twice opens one subscription", .tags(.critical, .integration))
    func startListeningIsIdempotent() async {
        // Given
        let (sut, source, counter) = makeSUT()
        let stream = await sut.updates()

        // When it is started twice and an update is then handled (proving the listener is running)
        await sut.startListening()
        await sut.startListening()
        let purchase = record("p", StoreProductID.bribeSmall, counter: counter)
        await source.push(purchase)
        _ = await nextBroadcast(stream)

        // Then one subscription to the source, and the record finished once, not once per
        // listener (wrong implementation: spawns a task per call; the fixture gives each
        // subscription its own stream, so a second listener that has subscribed by now finishes
        // the record again. One that subscribes later still shows in the count — it is read after
        // the first broadcast, so a very late second subscription is the one case this misses)
        #expect(await source.updatesSubscriptionCount == 1)
        #expect(await counter.count(for: "p") == 1)
        await sut.stopListening()
    }

    @Test("After stopListening a later update is not finished", .tags(.integration))
    func stopListeningStopsHandling() async {
        // Given a listener that has handled one update
        let (sut, source, counter) = makeSUT()
        let stream = await sut.updates()
        await sut.startListening()
        await source.push(record("before", StoreProductID.bribeSmall, counter: counter))
        _ = await nextBroadcast(stream)

        // When it is stopped
        await sut.stopListening()

        // Then its subscription to the source ends — wrong implementation: stopListening does not
        // cancel the task, so this never returns and the suite's time limit fails the test
        await source.waitUntilUnsubscribed()

        // And a later update reaches no listener
        await source.push(record("after", StoreProductID.bribeSmall, counter: counter))
        #expect(await counter.count(for: "before") == 1)
        #expect(await counter.count(for: "after") == 0)
    }

    // MARK: - Restore

    @Test("Restore syncs with the source and broadcasts the re-derived entitlements", .tags(.critical, .integration))
    func restoreSyncsAndBroadcasts() async throws {
        // Given a free service with a subscriber, whose source will report a purchase after sync
        let (sut, source, counter) = makeSUT()
        let stream = await sut.updates()
        await source.setCurrent([record("plus", StoreProductID.plus, counter: counter)])

        // When
        try await sut.restore()
        let value = await nextBroadcast(stream)

        // Then (wrong implementation: restore() never calls sync, or does not broadcast)
        #expect(await source.syncCount == 1)
        #expect(value?.features == allFeatures)
    }

    @Test(
        "A slower, older derivation never overwrites a newer one",
        .tags(.critical, .integration)
    )
    func aStaleBroadcastNeverWins() async throws {
        // Given an owner, a subscriber, and a first Restore whose read snapshots "owns Foodge+"
        // and then stalls
        let (sut, source, counter) = makeSUT()
        await source.setCurrent([record("plus", StoreProductID.plus, counter: counter)])
        let stream = await sut.updates()
        await source.holdNextCurrentEntitlements()
        let first = Task { try await sut.restore() }
        await source.waitUntilReadIsHeld()

        // When the purchase is refunded and a second Restore completes before the first resumes
        await source.setCurrent([])
        try await sut.restore()
        await source.releaseHeldRead()
        try await first.value

        // Then the value left for subscribers is the refund, not the stale ownership — wrong
        // implementation: yields whatever each derivation returns, so the late stale one lands
        // last (D168). The stream buffers only its newest value.
        var iterator = stream.makeAsyncIterator()
        #expect(await iterator.next() == .free)
    }

    @Test("The live service offers purchases and Restore (D177)")
    func liveServiceOffersPurchases() {
        // Given the live-shaped service
        let (sut, _, _) = makeSUT()

        // Then — oracle: the product rule; wrong implementation: false, which hides Restore from
        // every real buyer
        #expect(sut.offersPurchases)
    }

    @Test("A sync failure propagates to the caller", .tags(.critical))
    func restoreFailurePropagates() async {
        // Given a source whose sync fails
        let (sut, source, _) = makeSUT()
        await source.setSyncError(FixtureFailure("offline"))

        // Then — wrong implementation: swallows the error with try?
        await #expect(throws: FixtureFailure.self) {
            try await sut.restore()
        }
        #expect(await source.syncCount == 1)
    }

    // MARK: - Unfinished transactions (D189)

    /// The broadcast already waiting in `stream`, or `nil`. `processUnfinished()` has broadcast by the
    /// time it returns, so a present value is read at once; the bounded yield race only lets a
    /// missing broadcast fail the test instead of stalling it.
    private func broadcastAlreadySent(_ stream: AsyncStream<Entitlements>) async -> Entitlements? {
        await withTaskGroup(of: Entitlements?.self) { group in
            group.addTask {
                var iterator = stream.makeAsyncIterator()
                return await iterator.next()
            }
            group.addTask {
                for _ in 0..<20_000 {
                    await Task.yield()
                }
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }

    @Test("processUnfinished finishes a verified record once and never an unverified one", .tags(.critical))
    func processUnfinishedFinishesOnlyVerified() async {
        // Given the App Store holds an unverified and a verified record, neither finished
        let counter = FinishCounter()
        let (sut, source, _) = makeSUT(unfinished: [
            record("bad", StoreProductID.plus, verified: false, counter: counter),
            record("good", StoreProductID.bribeSmall, counter: counter)
        ])

        // When
        await sut.processUnfinished()

        // Then — wrong implementation: finishes everything (D171), or nothing
        #expect(await counter.count(for: "good") == 1)
        #expect(await counter.count(for: "bad") == 0)
        #expect(await source.unfinishedReadCount == 1)
    }

    @Test("processUnfinished broadcasts the value derived after finishing", .tags(.critical))
    func processUnfinishedBroadcastsDerivedValue() async {
        // Given a purchase that only appears in the history once its record has been finished, and a
        // subscriber: finish changes what the source reports, as StoreKit's records do
        let counter = FinishCounter()
        let (sut, source, _) = makeSUT()
        let bribe = record("bribe", StoreProductID.bribeMedium, counter: counter)
        let waiting = PurchaseRecord(
            productID: bribe.productID,
            purchaseDate: bribe.purchaseDate,
            revocationDate: nil,
            isVerified: true,
            finish: { await source.setHistory([bribe]) }
        )
        await source.setUnfinished([waiting])
        let stream = await sut.updates()

        // When
        await sut.processUnfinished()
        let value = await broadcastAlreadySent(stream)

        // Then — oracle: the literal day and tier of the scripted purchase. The history was empty
        // until finish ran, so the value can only carry the bribe if the service derived it after
        // finishing. Wrong implementation: never broadcasts, or derives before finishing
        #expect(value?.bribes == [BribeRecord(localDayKey: "2026-11-01", tier: .medium)])
    }

    @Test("processUnfinished called from a cancelled task does not broadcast", .tags(.critical))
    func processUnfinishedFromCancelledTaskDoesNotBroadcast() async {
        // Given an owner with a subscriber and one verified unfinished record
        let counter = FinishCounter()
        let plus = record("plus", StoreProductID.plus, counter: counter)
        let (sut, _, _) = makeSUT(current: [plus], unfinished: [plus])
        let stream = await sut.updates()

        // When the caller is already cancelled when it calls in. The task is cancelled right
        // after creation; the loop waits until the cancel is visible, then calls in.
        let caller = Task {
            while !Task.isCancelled {
                await Task.yield()
            }
            await sut.processUnfinished()
        }
        caller.cancel()
        await caller.value

        // Then nothing was broadcast: StoreKit's sequences end early under cancellation, so the
        // value derived there could be truncated and falsely empty. Wrong implementation: broadcasts
        // regardless of the caller's cancellation. (Whether the record is finished is not pinned.)
        #expect(await broadcastAlreadySent(stream) == nil)
    }

    @Test("processUnfinished broadcasts even when nothing was unfinished", .tags(.critical))
    func processUnfinishedBroadcastsWhenEmpty() async {
        // Given the purchase was already finished elsewhere: owned, nothing left unfinished
        let counter = FinishCounter()
        let (sut, _, _) = makeSUT(current: [record("plus", StoreProductID.plus, counter: counter)])
        let stream = await sut.updates()

        // When
        await sut.processUnfinished()
        let value = await broadcastAlreadySent(stream)

        // Then — wrong implementation: broadcasts only when it finished something
        #expect(value?.features == allFeatures)
    }

    @Test("startListening sweeps unfinished records at launch: verified once, unverified never", .tags(.integration))
    func launchSweepFinishesOnlyVerified() async {
        // Given an unverified record ahead of a verified one in the unfinished list (swept in order,
        // so the verified one's finish proves the unverified one has been seen)
        let counter = FinishCounter()
        let (sut, source, _) = makeSUT(unfinished: [
            record("bad", StoreProductID.plus, verified: false, counter: counter),
            record("good", StoreProductID.bribeSmall, counter: counter)
        ])

        // When the listener starts
        await sut.startListening()
        // Bounded, so a missing sweep fails the expectations below instead of hanging.
        for _ in 0..<20_000 {
            if await counter.count(for: "good") > 0 { break }
            await Task.yield()
        }
        await sut.stopListening()

        // Then — wrong implementation: no sweep, or finishing the unverified one. The read count
        // only shows the source had been asked once by the time the sweep finished; a second sweep
        // that ran later, or after stopListening, is not observed here.
        #expect(await counter.count(for: "good") == 1)
        #expect(await counter.count(for: "bad") == 0)
        #expect(await source.unfinishedReadCount == 1)
    }

    @Test("The launch sweep broadcasts the derived value once it finished something", .tags(.integration))
    func launchSweepBroadcastsDerivedValue() async {
        // Given a Foodge+ purchase that is owned and still unfinished, with a subscriber
        let counter = FinishCounter()
        let plus = record("plus", StoreProductID.plus, counter: counter)
        let (sut, _, _) = makeSUT(current: [plus], unfinished: [plus])
        let stream = await sut.updates()

        // When the listener starts
        await sut.startListening()
        let value = await nextBroadcast(stream)
        await sut.stopListening()

        // Then — wrong implementation: sweeps without broadcasting
        #expect(value?.features == allFeatures)
        #expect(await counter.count(for: "plus") == 1)
    }

    @Test("The launch sweep broadcasts nothing when there was nothing unfinished", .tags(.integration))
    func launchSweepWithNothingUnfinishedDoesNotBroadcast() async {
        // Given an owner with nothing unfinished, and a subscriber
        let counter = FinishCounter()
        let (sut, source, _) = makeSUT(current: [record("plus", StoreProductID.plus, counter: counter)])
        let stream = await sut.updates()

        // When the listener starts and the sweep has read the source (bounded, so a missing sweep
        // fails below instead of hanging), then gets room to broadcast if it were going to
        await sut.startListening()
        for _ in 0..<20_000 {
            if await source.unfinishedReadCount > 0 { break }
            await Task.yield()
        }
        for _ in 0..<1_000 {
            await Task.yield()
        }
        let value = await broadcastAlreadySent(stream)
        await sut.stopListening()

        // Then — wrong implementation: broadcasts after every sweep, not only one that finished
        // something. The window is bounded: a broadcast arriving later than it would be missed
        #expect(await source.unfinishedReadCount == 1)
        #expect(value == nil)
    }
}
