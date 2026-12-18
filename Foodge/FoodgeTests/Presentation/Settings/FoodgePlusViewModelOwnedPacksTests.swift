//
//  FoodgePlusViewModelOwnedPacksTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 19/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// `FoodgePlusViewModel.ownedPacks` follows the entitlements the same way `ownsPlus` does, so the
/// Today flow can relay it (D168, D198). New file: the existing suite is not touched.
@MainActor
@Suite("Foodge+ view model, owned packs", .tags(.unit), .timeLimit(.minutes(1)))
struct FoodgePlusViewModelOwnedPacksTests {
    private func makeSUT(
        current: Entitlements = .free
    ) -> (sut: FoodgePlusViewModel, provider: FixtureEntitlementProvider) {
        let provider = FixtureEntitlementProvider(current: current)
        return (FoodgePlusViewModel(entitlements: provider), provider)
    }

    private func observe(
        _ sut: FoodgePlusViewModel,
        _ provider: FixtureEntitlementProvider,
        pushing updates: [Entitlements] = []
    ) async {
        let observing = Task { await sut.observe() }
        await provider.waitUntilSubscribed()
        for update in updates {
            await provider.push(update)
        }
        await provider.finish()
        await observing.value
    }

    @Test("Before anything is observed no pack is owned")
    func freeByDefault() {
        // Catches: a default that hands out the pack before the first entitlement read.
        let (sut, _) = makeSUT()
        #expect(sut.ownedPacks.isEmpty)
    }

    @Test("An update granting Foodge+ owns the plant-based pack", .tags(.critical))
    func updateGrantsThePack() async {
        // Given current() answers free, so only the update can set the pack
        let (sut, provider) = makeSUT()

        // When an update with every feature arrives
        await observe(sut, provider, pushing: [.foodgePlus])

        // Then. Catches: ownedPacks never assigned in apply
        #expect(sut.ownedPacks == [.plantBased])
    }

    @Test("The initial read is applied to ownedPacks")
    func initialReadOwnsThePack() async {
        // Catches: ownedPacks set only on updates, not on the first current() read.
        let (sut, provider) = makeSUT(current: .foodgePlus)
        await observe(sut, provider)
        #expect(sut.ownedPacks == [.plantBased])
    }

    @Test("A refund update empties ownedPacks", .tags(.critical))
    func refundEmptiesThePacks() async {
        // Given the pack is owned on the first read
        let (sut, provider) = makeSUT(current: .foodgePlus)

        // When a free update arrives. Catches: ownership latching once granted (D168)
        await observe(sut, provider, pushing: [.free])

        // Then
        #expect(sut.ownedPacks.isEmpty)
    }

    @Test("Owning every feature except the pack does not own the pack")
    func missingPackFeatureOwnsNoPack() async {
        // Catches: deriving pack ownership from ownsPlus (all features) or from any feature.
        let (sut, provider) = makeSUT()
        let withoutPack = Entitlements(
            features: Set(FoodgeFeature.allCases).subtracting([.plantBasedPack]),
            bribes: []
        )

        await observe(sut, provider, pushing: [withoutPack])

        #expect(sut.ownedPacks.isEmpty)
    }

    @Test("Owning only the pack feature owns the pack without owning Foodge+")
    func packFeatureAloneOwnsThePack() async {
        // Catches: deriving pack ownership from ownsPlus (all features) instead of the feature.
        let (sut, provider) = makeSUT()

        await observe(sut, provider, pushing: [Entitlements(features: [.plantBasedPack], bribes: [])])

        #expect(sut.ownedPacks == [.plantBased])
        #expect(!sut.ownsPlus)
    }
}
