//
//  RestoreStateMessageTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 03/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// What the Restore row says for each answer. The oracle is the copy the owner approved in the
/// ledger (D179, D181, D183), not the extension's own table: a regression to an earlier wording —
/// "Foodge+ restored.", "Couldn’t reach the App Store." — fails here.
@Suite("Restore messages", .tags(.unit))
struct RestoreStateMessageTests {
    @Test("Owned after the sync says Foodge+ is on the account, never that it was restored (D181)")
    func ownedSaysOnTheAccount() {
        #expect(FoodgePlusViewModel.RestoreState.restored(ownsPlus: true).message?.key == "Foodge+ is on this Apple Account.")
    }

    @Test("Nothing found says so (D179)")
    func nothingFoundSaysSo() {
        #expect(
            FoodgePlusViewModel.RestoreState.restored(ownsPlus: false).message?.key
                == "Nothing to restore on this Apple Account."
        )
    }

    @Test("A failure names no cause (D183)")
    func failureNamesNoCause() {
        #expect(FoodgePlusViewModel.RestoreState.failed(.restoreFailed).message?.key == "Restore didn’t finish. Try again.")
    }

    @Test("Idle and restoring say nothing — a cancel lands on idle, so it is silent (D178)")
    func idleAndRestoringAreSilent() {
        #expect(FoodgePlusViewModel.RestoreState.idle.message == nil)
        #expect(FoodgePlusViewModel.RestoreState.restoring.message == nil)
    }
}
