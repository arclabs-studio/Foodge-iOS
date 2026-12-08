//
//  StoreKitEntitlementService.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// Derives what the person owns from the App Store's records, and keeps it current.
///
/// Nothing is stored (D161): every answer is read fresh from the ``TransactionSource``, so a
/// refund takes effect at the next read with no flag to clear (D168). A live refund reaches a
/// running app only if StoreKit delivers it as an update; otherwise at the next launch.
///
/// A purchase reaches it two ways: as an update, or through ``processUnfinished()`` when a
/// StoreKit view reports one finished (D189). The listener is started once, by `AppLaunch`, and
/// runs for the life of the process. A
/// demonstration session never builds this type, so nothing a demonstration does can reach
/// StoreKit (D169); the live listener keeps running underneath it.
actor StoreKitEntitlementService: EntitlementProviding {
    private let source: any TransactionSource
    private let calendar: Calendar

    private var listener: Task<Void, Never>?
    private var subscribers: [UUID: AsyncStream<Entitlements>.Continuation] = [:]

    /// Bumped by every broadcast. Deriving suspends on the source, so two broadcasts can overlap —
    /// a transaction update and a Restore, say — and the one that read first could otherwise
    /// resume last and leave subscribers on the older value: after a refund, a stale "owns
    /// Foodge+" (D168).
    private var broadcastGeneration = 0

    init(source: any TransactionSource, calendar: Calendar) {
        self.source = source
        self.calendar = calendar
    }

    /// The live service is the one provider that reaches the App Store (D177).
    nonisolated var offersPurchases: Bool {
        true
    }

    func current() async -> Entitlements {
        let owned = await source.currentEntitlements()
        let history = await source.consumableHistory()
        return Self.derive(owned: owned, history: history, calendar: calendar)
    }

    /// Buffers only the newest value: entitlement is state, and a slow subscriber should catch up
    /// to what is owned now rather than replay what was owned before.
    func updates() -> AsyncStream<Entitlements> {
        let (stream, continuation) = AsyncStream.makeStream(
            of: Entitlements.self,
            bufferingPolicy: .bufferingNewest(1)
        )
        let id = UUID()
        subscribers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(id) }
        }
        return stream
    }

    func restore() async throws {
        try await source.sync()
        await broadcast()
    }

    /// Broadcasts even when nothing was unfinished: the purchase may already have been finished by
    /// the launch sweep, and the caller is waiting on the new value either way (D189).
    ///
    /// Runs on the caller's task. If that task is cancelled, nothing is broadcast — StoreKit's
    /// sequences end early under cancellation, so the value would be a truncated, falsely empty
    /// one, the same rule as ``stopListening()``. What was finished stays finished.
    func processUnfinished() async {
        await finishUnfinished()
        guard !Task.isCancelled else { return }
        await broadcast()
    }

    /// Starts handling transaction updates. A second call while listening does nothing, so there
    /// is never more than one subscription to the source's updates.
    ///
    /// Returns once the listening task exists, not once it is iterating: the subscription itself
    /// is made inside that task. The task holds the service strongly until ``stopListening()`` —
    /// the service is meant to live as long as the app.
    func startListening() {
        guard listener == nil else { return }
        listener = Task {
            await self.listen()
        }
    }

    /// Stops pulling new updates. A record already being handled is still finished, but is not
    /// broadcast: StoreKit's sequences end early under cancellation, so a value derived then could
    /// be a truncated, falsely empty one.
    func stopListening() {
        listener?.cancel()
        listener = nil
    }

    // MARK: - Private

    /// Asks for the updates stream before sweeping, so the subscription is at least requested first
    /// (the source's task may start iterating a moment later; nothing here proves the order). Then
    /// sweeps once for what an earlier run left unfinished: one probe relaunch found nothing
    /// redelivered on `updates`, and Apple's "Getting started with In-App Purchase using StoreKit
    /// views" sample sweeps `Transaction.unfinished` at startup too (D189).
    /// Broadcasts after the sweep only if it finished something.
    private func listen() async {
        let updates = await source.updates()
        if await finishUnfinished() > 0, !Task.isCancelled {
            await broadcast()
        }
        for await record in updates {
            await handle(record)
        }
    }

    /// Finishes every verified unfinished record, in order, and returns how many. Unverified ones
    /// are left unfinished and grant nothing (D171).
    ///
    /// The actor is reentrant: the launch sweep, ``processUnfinished()`` and an update can each
    /// reach the same record across a suspension, so one transaction may be finished more than
    /// once. Nothing here depends on it being finished exactly once.
    @discardableResult
    private func finishUnfinished() async -> Int {
        var finished = 0
        for record in await source.unfinished() where record.isVerified {
            await record.finish()
            finished += 1
        }
        return finished
    }

    /// Unverified records grant nothing and are left unfinished (D171). A verified one — revoked
    /// included — is finished, then the re-derived value is broadcast.
    ///
    /// Apple asks for content to be delivered before `finish()`. Foodge delivers nothing of its
    /// own: what is owned is read back from StoreKit's records, which `finish()` does not remove
    /// (`currentEntitlements` keeps non-consumables; `Transaction.all` keeps finished bribes under
    /// `SKIncludeConsumableInAppPurchaseHistory`). Finishing first makes the broadcast the point at
    /// which a record is fully handled.
    private func handle(_ record: PurchaseRecord) async {
        guard record.isVerified else { return }
        await record.finish()
        guard !Task.isCancelled else { return }
        await broadcast()
    }

    /// Yields only if no later broadcast has started meanwhile; that later one read the source
    /// after this one did, so its value is at least as fresh.
    private func broadcast() async {
        broadcastGeneration += 1
        let generation = broadcastGeneration
        let value = await current()
        guard generation == broadcastGeneration else { return }
        for continuation in subscribers.values {
            continuation.yield(value)
        }
    }

    private func removeSubscriber(_ id: UUID) {
        subscribers[id] = nil
    }

    /// The whole entitlement rule. Foodge+ is one non-consumable, so it grants every feature or
    /// none; a bribe counts only while verified and not refunded (D157, D168).
    static func derive(owned: [PurchaseRecord], history: [PurchaseRecord], calendar: Calendar) -> Entitlements {
        let ownsPlus = owned.contains { record in
            record.isVerified && record.revocationDate == nil && record.productID == StoreProductID.plus
        }
        let bribes = history
            .filter { $0.isVerified && $0.revocationDate == nil }
            .sorted { $0.purchaseDate < $1.purchaseDate }
            .compactMap { record in
                StoreProductID.bribeTier(for: record.productID).map { tier in
                    BribeRecord(
                        localDayKey: LocalDayKey.key(for: record.purchaseDate, in: calendar.timeZone),
                        tier: tier
                    )
                }
            }
        return Entitlements(features: ownsPlus ? Set(FoodgeFeature.allCases) : [], bribes: bribes)
    }
}
