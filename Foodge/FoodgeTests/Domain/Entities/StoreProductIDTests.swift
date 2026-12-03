//
//  StoreProductIDTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 01/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// The product identifiers are an external contract. The literals below are the ones the owner
/// confirmed for App Store Connect on 1 Dec 2026; a typo in production is a product that never
/// loads, which no compiler can see. They guard the Swift constants only — App Store Connect
/// itself is checked by hand in WU-30-I. `Foodge.storekit` is checked separately, from the file.
@Suite("Store product IDs", .tags(.unit))
struct StoreProductIDTests {
    private struct StoreKitConfiguration: Decodable {
        struct Product: Decodable {
            let productID: String
            let type: String
        }

        let products: [Product]
    }

    /// Read from the source tree via `#filePath`, as `UIStringLocalizationTests` reads its
    /// catalogue, so the test does not depend on the file being bundled into the app. Like that
    /// suite, it needs a simulator: a device has no build-machine path.
    private static let configurationURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // .../Data/Purchases → drops the file name
        .deletingLastPathComponent() // .../Data
        .deletingLastPathComponent() // .../FoodgeTests
        .deletingLastPathComponent() // the project root, sibling of Foodge/ and FoodgeTests/
        .appendingPathComponent("Foodge/Foodge.storekit")

    @Test("Foodge.storekit declares exactly these products, with these types")
    func theStoreKitConfigurationMatchesTheConstants() throws {
        // Given the configuration Xcode runs local purchases against
        let data = try Data(contentsOf: Self.configurationURL)
        let configuration = try JSONDecoder().decode(StoreKitConfiguration.self, from: data)

        // Then — wrong state: a product renamed in one place and not the other, or a bribe set up
        // as non-consumable, which would never reach bribe history
        let declared = Dictionary(uniqueKeysWithValues: configuration.products.map { ($0.productID, $0.type) })
        #expect(declared == [
            StoreProductID.plus: "NonConsumable",
            StoreProductID.bribeSmall: "Consumable",
            StoreProductID.bribeMedium: "Consumable",
            StoreProductID.bribeLarge: "Consumable"
        ])
    }

    @Test("The identifiers match the App Store Connect products")
    func identifiersMatchTheStoreCatalogue() {
        #expect(StoreProductID.plus == "com.arclabs.foodge.plus")
        #expect(StoreProductID.bribeSmall == "com.arclabs.foodge.tip.small")
        #expect(StoreProductID.bribeMedium == "com.arclabs.foodge.tip.medium")
        #expect(StoreProductID.bribeLarge == "com.arclabs.foodge.tip.large")
    }

    @Test("Each bribe identifier maps to its tier", arguments: [
        ("com.arclabs.foodge.tip.small", BribeTier.small),
        ("com.arclabs.foodge.tip.medium", BribeTier.medium),
        ("com.arclabs.foodge.tip.large", BribeTier.large)
    ])
    func bribeTierMapping(productID: String, tier: BribeTier) {
        // Wrong implementation: swapped or shifted tiers
        #expect(StoreProductID.bribeTier(for: productID) == tier)
    }

    @Test("Foodge+ and unknown identifiers are not bribes", arguments: [
        "com.arclabs.foodge.plus",
        "com.arclabs.foodge.tip",
        "com.arclabs.foodge.tip.huge",
        ""
    ])
    func nonBribesHaveNoTier(productID: String) {
        // Wrong implementation: prefix match on "com.arclabs.foodge" or a default tier
        #expect(StoreProductID.bribeTier(for: productID) == nil)
    }
}
