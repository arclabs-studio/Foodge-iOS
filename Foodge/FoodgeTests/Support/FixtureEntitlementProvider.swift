//
//  FixtureEntitlementProvider.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 03/12/2026.
//

@testable import Foodge
import Foundation

/// A scripted ``EntitlementProviding`` for view-model tests.
///
/// Like the real service, the updates stream only carries values pushed **after** `updates()` was
/// called: a push with nobody subscribed is dropped. That is what lets a test tell a view model
/// that subscribes before its first read from one that reads first and misses an update. A
/// `finish()` with nobody subscribed is remembered, so a late subscriber's loop still ends.
///
/// `current()` and `restore()` can each be held at a gate, so a test can interleave an update
/// with a read or a sync that is still in flight.
actor FixtureEntitlementProvider: EntitlementProviding {
    nonisolated let offersPurchases: Bool

    private var currentValue: Entitlements
    private var continuation: AsyncStream<Entitlements>.Continuation?
    private var isFinished = false

    private var restoreError: (any Error)?
    private var currentAfterRestore: Entitlements?
    private var currentAfterPurchase: Entitlements?

    /// Set by ``holdNextCurrent()``: the next read takes its snapshot, then suspends until
    /// ``releaseHeldCurrent()`` — the way a slow read lets an update overtake it.
    private var holdsNextCurrent = false
    private var heldCurrent: CheckedContinuation<Void, Never>?
    /// Set by ``holdRestore()``: every sync suspends until ``releaseRestore()``.
    private var holdsRestore = false
    private var heldRestores: [CheckedContinuation<Void, Never>] = []

    private(set) var isSubscribed = false
    private(set) var currentReadCount = 0
    private(set) var restoreCount = 0
    private(set) var processUnfinishedCount = 0

    init(
        offersPurchases: Bool = true,
        current: Entitlements = .free,
        restoreError: (any Error)? = nil,
        currentAfterRestore: Entitlements? = nil,
        currentAfterPurchase: Entitlements? = nil
    ) {
        self.offersPurchases = offersPurchases
        currentValue = current
        self.restoreError = restoreError
        self.currentAfterRestore = currentAfterRestore
        self.currentAfterPurchase = currentAfterPurchase
    }

    /// What `current()` answers from now on, without any update being emitted.
    func setCurrent(_ entitlements: Entitlements) {
        currentValue = entitlements
    }

    /// Delivers a value to the subscriber, as a handled transaction update would. Dropped if
    /// nobody has subscribed yet.
    func push(_ entitlements: Entitlements) {
        continuation?.yield(entitlements)
    }

    /// Ends the stream, so a consumer's loop returns — now, or as soon as it subscribes.
    func finish() {
        isFinished = true
        continuation?.finish()
    }

    /// Returns once `updates()` has been called. Hangs (and hits the suite's time limit) if the
    /// consumer never subscribes.
    func waitUntilSubscribed() async {
        while !isSubscribed {
            await Task.yield()
        }
    }

    /// Returns once `current()` has been read at least `count` times.
    func waitUntilCurrentReads(_ count: Int) async {
        while currentReadCount < count {
            await Task.yield()
        }
    }

    func holdNextCurrent() {
        holdsNextCurrent = true
    }

    /// Returns once a held read has taken its snapshot and suspended.
    func waitUntilCurrentIsHeld() async {
        while heldCurrent == nil {
            await Task.yield()
        }
    }

    func releaseHeldCurrent() {
        heldCurrent?.resume()
        heldCurrent = nil
    }

    func holdRestore() {
        holdsRestore = true
    }

    /// Returns once a sync has started and suspended at the gate.
    func waitUntilRestoreIsHeld() async {
        while heldRestores.isEmpty {
            await Task.yield()
        }
    }

    func releaseRestore() {
        holdsRestore = false
        for held in heldRestores {
            held.resume()
        }
        heldRestores.removeAll()
    }

    func current() async -> Entitlements {
        currentReadCount += 1
        let snapshot = currentValue
        if holdsNextCurrent {
            holdsNextCurrent = false
            await withCheckedContinuation { heldCurrent = $0 }
        }
        return snapshot
    }

    func updates() async -> AsyncStream<Entitlements> {
        isSubscribed = true
        let (stream, continuation) = AsyncStream.makeStream(of: Entitlements.self)
        self.continuation = continuation
        if isFinished {
            continuation.finish()
        }
        return stream
    }

    /// Throws the scripted error; otherwise switches `current()` to the scripted post-restore value.
    func restore() async throws {
        restoreCount += 1
        if holdsRestore {
            await withCheckedContinuation { heldRestores.append($0) }
        }
        if let restoreError {
            throw restoreError
        }
        if let currentAfterRestore {
            currentValue = currentAfterRestore
        }
    }
}

extension FixtureEntitlementProvider {
    /// Counts the call and switches `current()` to the scripted post-purchase value, if any. Pushes
    /// nothing on the updates stream: a test that sees the value must have got it from `current()`.
    func processUnfinished() async {
        processUnfinishedCount += 1
        if let currentAfterPurchase {
            currentValue = currentAfterPurchase
        }
    }
}

extension Entitlements {
    /// Owns every feature — what owning Foodge+ means.
    static var foodgePlus: Entitlements {
        Entitlements(features: Set(FoodgeFeature.allCases), bribes: [])
    }
}
