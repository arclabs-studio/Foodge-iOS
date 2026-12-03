//
//  DemonstrationEntitlementsTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 01/12/2026.
//

@testable import Foodge
import Testing

/// Demonstration mode shows Foodge+ unlocked and has no purchase history (D169).
@Suite("Demonstration entitlements", .tags(.unit, .critical), .timeLimit(.minutes(1)))
struct DemonstrationEntitlementsTests {
    @Test("Every feature is owned and there are no bribes")
    func everyFeatureOwnedNoBribes() async {
        // Given
        let sut = DemonstrationEntitlements()

        // When
        let entitlements = await sut.current()

        // Then — oracle: the full case list; wrong implementation: returns .free, or a hard-coded subset
        #expect(entitlements.features == Set(FoodgeFeature.allCases))
        #expect(entitlements.bribes.isEmpty)
        for feature in FoodgeFeature.allCases {
            #expect(entitlements.owns(feature))
        }
    }

    @Test("Restore does nothing and does not throw")
    func restoreIsANoOp() async throws {
        // Given
        let sut = DemonstrationEntitlements()

        // When
        try await sut.restore()

        // Then the entitlements are unchanged (wrong implementation: throws "unsupported")
        #expect(await sut.current().features == Set(FoodgeFeature.allCases))
    }

    @Test("It does not offer purchases or Restore")
    func offersNoPurchases() {
        // Given
        let sut = DemonstrationEntitlements()

        // Then — oracle: the product rule (D177); wrong implementation: true, which shows a buy button over a store it cannot reach
        #expect(!sut.offersPurchases)
    }
}
