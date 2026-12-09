//
//  FixtureTransactionSource.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 01/12/2026.
//

@testable import Foodge
import Foundation

/// Counts, per record, how many times its `finish` closure ran. An actor, so concurrent finishes
/// from the listener cannot race the assertion that reads them (D11).
actor FinishCounter {
    private var counts: [String: Int] = [:]

    func increment(_ key: String) {
        counts[key, default: 0] += 1
    }

    func count(for key: String) -> Int {
        counts[key, default: 0]
    }
}

/// A scripted stand-in for StoreKit behind the ``TransactionSource`` seam (D173).
///
/// `updates()` hands out one buffered stream, so a record pushed before the service has started
/// reading is not lost; the subscription counter is what proves how many times the service asked.
actor FixtureTransactionSource: TransactionSource {
    private var current: [PurchaseRecord]
    private var history: [PurchaseRecord]
    /// What `unfinished()` answers. Scripted: unlike StoreKit, a record whose `finish` ran is NOT
    /// dropped from a later answer, because `finish` is an opaque closure here. A test that sweeps
    /// twice must script the second answer itself with ``setUnfinished(_:)``.
    private var unfinishedRecords: [PurchaseRecord]
    private var syncError: (any Error)?

    /// One continuation per `updates()` call, so a second listener would receive — and finish —
    /// every pushed record a second time.
    private var subscribers: [UUID: AsyncStream<PurchaseRecord>.Continuation] = [:]
    /// Records pushed while nobody was subscribed, delivered to the next subscriber — the listener
    /// subscribes inside its own task, so a test cannot otherwise be sure it subscribed first.
    private var pending: [PurchaseRecord] = []

    /// Set by ``holdNextCurrentEntitlements()``: the next read takes its snapshot, then suspends
    /// until ``releaseHeldRead()`` — the way a slow StoreKit read lets a newer one overtake it.
    private var holdsNextRead = false
    private var heldRead: CheckedContinuation<Void, Never>?

    private(set) var updatesSubscriptionCount = 0
    private(set) var syncCount = 0
    private(set) var unfinishedReadCount = 0

    init(
        current: [PurchaseRecord] = [],
        history: [PurchaseRecord] = [],
        unfinished: [PurchaseRecord] = [],
        syncError: (any Error)? = nil
    ) {
        self.current = current
        self.history = history
        unfinishedRecords = unfinished
        self.syncError = syncError
    }

    func setCurrent(_ records: [PurchaseRecord]) {
        current = records
    }

    func setHistory(_ records: [PurchaseRecord]) {
        history = records
    }

    func setUnfinished(_ records: [PurchaseRecord]) {
        unfinishedRecords = records
    }

    func setSyncError(_ error: (any Error)?) {
        syncError = error
    }

    /// Delivers a record on the updates stream, as `Transaction.updates` is documented to. A probe
    /// found StoreKit-view purchases never arrive there (D189), so this models other sources only.
    func push(_ record: PurchaseRecord) {
        guard !subscribers.isEmpty else {
            pending.append(record)
            return
        }
        for continuation in subscribers.values {
            continuation.yield(record)
        }
    }

    /// Returns once every subscription has terminated — proof a cancelled listener stopped
    /// iterating, rather than an absence observed over some window. Hangs (and hits the suite's
    /// time limit) if a listener never lets go.
    func waitUntilUnsubscribed() async {
        while !subscribers.isEmpty {
            await Task.yield()
        }
    }

    func currentEntitlements() async -> [PurchaseRecord] {
        let snapshot = current
        if holdsNextRead {
            holdsNextRead = false
            await withCheckedContinuation { heldRead = $0 }
        }
        return snapshot
    }

    func holdNextCurrentEntitlements() {
        holdsNextRead = true
    }

    /// Returns once a held read has taken its snapshot and suspended.
    func waitUntilReadIsHeld() async {
        while heldRead == nil {
            await Task.yield()
        }
    }

    func releaseHeldRead() {
        heldRead?.resume()
        heldRead = nil
    }

    func consumableHistory() async -> [PurchaseRecord] {
        history
    }

    func unfinished() async -> [PurchaseRecord] {
        unfinishedReadCount += 1
        return unfinishedRecords
    }

    func updates() async -> AsyncStream<PurchaseRecord> {
        updatesSubscriptionCount += 1
        let (stream, continuation) = AsyncStream.makeStream(of: PurchaseRecord.self)
        let id = UUID()
        subscribers[id] = continuation
        continuation.onTermination = { _ in
            Task { await self.unsubscribe(id) }
        }
        for record in pending {
            continuation.yield(record)
        }
        pending.removeAll()
        return stream
    }

    private func unsubscribe(_ id: UUID) {
        subscribers[id] = nil
    }

    func sync() async throws {
        syncCount += 1
        if let syncError {
            throw syncError
        }
    }

    /// A record whose `finish` increments `counter` under `id`.
    static func record(
        id: String,
        productID: String,
        purchaseDate: Date = TestCalendar.date(2026, 11, 1, 12),
        revocationDate: Date? = nil,
        isVerified: Bool = true,
        counter: FinishCounter
    ) -> PurchaseRecord {
        PurchaseRecord(
            productID: productID,
            purchaseDate: purchaseDate,
            revocationDate: revocationDate,
            isVerified: isVerified,
            finish: { await counter.increment(id) }
        )
    }
}

extension StoreKitEntitlementService {
    /// A live-shaped service over an empty scripted source, for tests that need an `AppLaunch` but
    /// are not about entitlements. `AppLaunch`'s default builds the real `StoreKitTransactionSource`,
    /// and `load()` would then start a real `Transaction.updates` listener inside the test host.
    static func hermetic() -> StoreKitEntitlementService {
        StoreKitEntitlementService(source: FixtureTransactionSource(), calendar: TestCalendar.madrid)
    }
}
