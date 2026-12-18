//
//  FoodgePlusViewModel.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

/// Whether Foodge+ is owned, whether it can be bought here at all, what Restore found, and which
/// bribes still stand.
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
    /// The catalogue packs owned, as the last applied value reported them. Empty until then, so a
    /// verdict requested before the first value arrives uses the base pool (D199).
    private(set) var ownedPacks: Set<CataloguePack> = []
    private(set) var restoreState: RestoreState = .idle
    /// Bribes that still stand, as the last applied value reported them. Decoration only: nothing
    /// that decides a verdict or a dish reads this (D157, D165).
    private(set) var bribes: [BribeRecord] = []
    /// Set when a purchase started from a StoreKit view failed, so the screen shows
    /// ``PurchaseFailureAlert``; the alert clears it on dismissal (D189).
    var isShowingPurchaseFailure = false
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

    /// Reacts to a purchase started from a StoreKit view (D189).
    ///
    /// A completed or pending purchase has the provider finish what StoreKit still holds, then
    /// reads what is owned — the same guarded read as ``restore()``: if any value is applied while
    /// the read is in flight, that one stands and this read is dropped; a later change broadcasts
    /// again. A read made on a cancelled task is dropped too: it may be truncated (D189). A
    /// pending one usually has nothing to finish yet; checking costs nothing. A cancel is not a
    /// failure and shows nothing.
    func purchaseFinished(_ outcome: PurchaseOutcome) async {
        switch outcome {
        case .completed, .pending:
            await entitlements.processUnfinished()
            let before = applied
            let value = await entitlements.current()
            if applied == before, !Task.isCancelled {
                apply(value)
            }
        case .cancelled:
            break
        case .failed:
            isShowingPurchaseFailure = true
        }
    }

    /// Clears a finished Restore's message when the screen showing it closes, so a later visit does
    /// not show an old answer. A Restore still running is left alone; its answer still arrives.
    func clearRestoreResult() {
        guard restoreState != .restoring else { return }
        restoreState = .idle
    }

    /// The biggest bribe standing for `revision`'s day, or `nil`. A refund drops it at the next
    /// update, so the stamp, the seal and the reaction go with it (D168).
    func bribeTier(for revision: SavedRevision) -> BribeTier? {
        bribes.standingTier(on: revision.localDayKey)
    }

    /// The jar is offered only where a purchase can be made — never in a demonstration (D169,
    /// D177) — and only under a verdict that has actually been saved.
    func showsBribeJar(for revision: SavedRevision?) -> Bool {
        offersPurchases && revision != nil
    }

    /// Foodge+ is one purchase that grants every feature, so a partial set is not Foodge+.
    private func apply(_ value: Entitlements) {
        applied += 1
        ownsPlus = FoodgeFeature.allCases.allSatisfy(value.owns)
        ownedPacks = value.ownedPacks
        bribes = value.bribes
    }
}
