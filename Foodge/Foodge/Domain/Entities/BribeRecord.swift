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
    /// Local midnight of the day the bribe was bought, in the calendar it was derived with.
    let day: Date
    let tier: BribeTier
}
