//
//  RestoreState+Message.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

extension FoodgePlusViewModel.RestoreState {
    /// What the row says once a Restore has an answer, or `nil` while there is nothing to say —
    /// including after a cancel (D178).
    var message: LocalizedStringResource? {
        switch self {
        case .idle, .restoring:
            nil
        case .restored(ownsPlus: true):
            LocalizedStringResource(
                "Foodge+ is on this Apple Account.",
                comment: "Restore completed and Foodge+ is owned — whether or not it was before the tap (D181)"
            )
        case .restored(ownsPlus: false):
            LocalizedStringResource(
                "Nothing to restore on this Apple Account.",
                comment: "Restore completed but found no purchase to restore (D179)"
            )
        case .failed:
            LocalizedStringResource(
                "Restore didn’t finish. Try again.",
                comment: "Restore did not complete; the cause is not known, so none is named (D183)"
            )
        }
    }
}
