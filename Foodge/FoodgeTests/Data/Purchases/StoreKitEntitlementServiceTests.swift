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
        calendar: Calendar = TestCalendar.madrid
    ) -> (sut: StoreKitEntitlementService, source: FixtureTransactionSource, counter: FinishCounter) {
        let source = FixtureTransactionSource(current: current, history: history)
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

        // Then the day is local midnight of the 29th (oracle: a literal local date), not a UTC day
        // or the purchase instant — wrong implementation: stores purchaseDate unchanged
        #expect(bribes == [BribeRecord(day: TestCalendar.date(2026, 3, 29), tier: .small)])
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
        let expectedDay = TestCalendar.date(2026, 3, 28, calendar: utc)
        #expect(await sut.current().bribes == [BribeRecord(day: expectedDay, tier: .large)])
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
        #expect(await sut.current().bribes == [BribeRecord(day: TestCalendar.date(2026, 10, 2), tier: .small)])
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
}
