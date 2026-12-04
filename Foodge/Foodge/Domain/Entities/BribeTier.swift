//
//  BribeTier.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// The three ways to bribe the judge, from small to scandalous (D157, prices D172, naming D185).
///
/// Ordered small < medium < large by an explicit rank — never the `String` raw value, which would
/// sort alphabetically — so the biggest bribe of a day is simply the `max`.
enum BribeTier: String, CaseIterable, Comparable, Hashable, Sendable {
    case small
    case medium
    case large

    static func < (lhs: BribeTier, rhs: BribeTier) -> Bool {
        lhs.rank < rhs.rank
    }

    private var rank: Int {
        switch self {
        case .small: 0
        case .medium: 1
        case .large: 2
        }
    }
}
