//
//  PurchaseOutcomeTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 04/12/2026.
//

@testable import Foodge
import StoreKit
import Testing

/// How a StoreKit view's completion result becomes a ``PurchaseOutcome`` (D189).
///
/// A verified or unverified `.success` transaction cannot be built outside StoreKit (D173), so
/// the `.success(.success(_))` to `.completed` branch is not covered here.
@Suite("Purchase outcome", .tags(.unit))
struct PurchaseOutcomeTests {
    @Test("A purchase pending approval is pending")
    func pendingResultIsPending() {
        // When / Then
        #expect(PurchaseOutcome(.success(.pending)) == .pending)
    }

    @Test("The person backing out of the sheet is cancelled, not failed")
    func userCancelledResultIsCancelled() {
        #expect(PurchaseOutcome(.success(.userCancelled)) == .cancelled)
    }

    @Test("A StoreKit userCancelled error is cancelled, not failed")
    func userCancelledErrorIsCancelled() {
        #expect(PurchaseOutcome(.failure(StoreKitError.userCancelled)) == .cancelled)
    }

    @Test("Any other error is failed")
    func otherErrorsAreFailed() {
        #expect(PurchaseOutcome(.failure(StoreKitError.unknown)) == .failed)
        #expect(PurchaseOutcome(.failure(StoreKitError.notAvailableInStorefront)) == .failed)
        #expect(PurchaseOutcome(.failure(FixtureFailure())) == .failed)
    }
}
