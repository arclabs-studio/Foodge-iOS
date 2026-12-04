//
//  BribeRecord.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// One bribe that still stands — verified and not refunded.
///
/// Its reward is cosmetic only: a judge reaction, a seal in History and a stamp on the verdict of
/// its local day (D157, D165). Nothing about it reaches the rule or the dish.
struct BribeRecord: Hashable, Sendable {
    /// The local day the bribe was bought, as a ``LocalDayKey`` in the time zone of the calendar it
    /// was derived with — the device's zone at the time entitlements are read. Built by the same
    /// function a case's key is, so the two match with `==` whenever the zones agree; after travel
    /// they can differ by a day (D186, D188).
    let localDayKey: String
    let tier: BribeTier
}

extension Sequence<BribeRecord> {
    /// The biggest tier bought on `localDayKey`, or `nil` when no bribe stands for that day.
    ///
    /// Several bribes on one day show one seal, one stamp and the biggest tier's reaction.
    func standingTier(on localDayKey: String) -> BribeTier? {
        lazy.filter { $0.localDayKey == localDayKey }.map(\.tier).max()
    }
}
