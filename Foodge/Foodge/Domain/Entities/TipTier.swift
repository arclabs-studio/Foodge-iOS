//
//  TipTier.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// The three "bribe the judge" tips (D157, prices D172).
enum TipTier: String, CaseIterable, Hashable, Sendable {
    case small
    case medium
    case large
}
