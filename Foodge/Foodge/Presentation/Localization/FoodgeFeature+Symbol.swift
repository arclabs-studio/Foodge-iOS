//
//  FoodgeFeature+Symbol.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

extension FoodgeFeature {
    /// The SF Symbol beside the feature on the Foodge+ sheet. `SymbolNameTests` asks the system
    /// that each one exists.
    var symbolName: String {
        switch self {
        case .caseFile:
            "folder.fill"
        case .plantBasedPack:
            "leaf.fill"
        case .alternateIcons:
            "app.badge.fill"
        }
    }
}
