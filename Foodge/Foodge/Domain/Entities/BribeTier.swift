//
//  BribeTier.swift
//  Foodge
//
//  Created by ARC Labs Studio on 01/12/2026.
//

import Foundation

/// The three ways to bribe the judge, from small to scandalous (D157, prices D172, naming D185).
enum BribeTier: String, CaseIterable, Hashable, Sendable {
    case small
    case medium
    case large
}
