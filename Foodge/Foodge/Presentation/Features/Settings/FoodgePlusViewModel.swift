//
//  FoodgePlusViewModel.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

/// Whether Foodge+ is owned, whether it can be bought here at all, and what Restore found.
///
/// Owned by `MainTabView`, so the value outlives the sheet and the later units that lock features
/// can present the same sheet without a second purchase state (D176).
@MainActor
@Observable
final class FoodgePlusViewModel {
    enum RestoreState: Hashable, Sendable {
        case idle
        case restoring
        /// The sync completed. `ownsPlus` is what was owned once it had, so the message says what
        /// the sync found rather than claiming something was restored (D179).
        case restored(ownsPlus: Bool)
        case failed(FoodgeError)
    }

    private(set) var ownsPlus = false
    private(set) var restoreState: RestoreState = .idle
    /// `false` in a demonstration: the purchase and Restore rows are not shown at all (D177).
    let offersPurchases: Bool

    @ObservationIgnored private let entitlements: any EntitlementProviding
    /// Bumped by every applied value. Restore reads ownership across a suspension, and an update
    /// can be applied meanwhile; this is how Restore tells its read is the older one and drops it.
    @ObservationIgnored private var applied = 0

    init(entitlements: any EntitlementProviding) {
        self.entitlements = entitlements
        offersPurchases = entitlements.offersPurchases
    }

    /// Follows what is owned for as long as the calling task runs — the owning view's `.task`.
    ///
    /// Subscribes before the first read, so an update that lands between the two is not lost: it
    /// waits in the stream and is applied after the read. If that update was derived before the
    /// read, the change behind the read broadcasts its own update, so the value converges.
    func observe() async {
        let updates = await entitlements.updates()
        apply(await entitlements.current())
        for await value in updates {
            apply(value)
        }
    }

    /// Re-syncs with the App Store. Only ever from the person's own tap on Restore.
    ///
    /// Ownership is read back from the provider after the sync, never assumed from its success,
    /// and a failure claims nothing. A cancel is not a failure and leaves no message (D178).
    func restore() async {
        guard restoreState != .restoring else { return }
        restoreState = .restoring
        do {
            try await entitlements.restore()
            let before = applied
            let value = await entitlements.current()
            // An update applied while this read was in flight arrived after it began, so it wins.
            if applied == before {
                apply(value)
            }
            restoreState = .restored(ownsPlus: ownsPlus)
        } catch FoodgeError.restoreCancelled {
            restoreState = .idle
        } catch {
            restoreState = .failed(.restoreFailed)
        }
    }

    /// Clears a finished Restore's message when the screen showing it closes, so a later visit does
    /// not show an old answer. A Restore still running is left alone; its answer still arrives.
    func clearRestoreResult() {
        guard restoreState != .restoring else { return }
        restoreState = .idle
    }

    /// Foodge+ is one purchase that grants every feature, so a partial set is not Foodge+.
    private func apply(_ value: Entitlements) {
        applied += 1
        ownsPlus = FoodgeFeature.allCases.allSatisfy(value.owns)
    }
}
