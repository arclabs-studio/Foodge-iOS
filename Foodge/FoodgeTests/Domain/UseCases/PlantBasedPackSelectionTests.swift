//
//  PlantBasedPackSelectionTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 19/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// A six-entry miniature: five base bowls and one pack bowl, all balanced, all the same diets,
/// the pack entry last (catalogue index 5, modulus 6).
private enum PackMini {
    static func bowl(_ name: String, pack: CataloguePack?) -> CatalogueEntry {
        CatalogueEntry(
            family: .riceBowls,
            variant: DishVariant(
                id: "mini.riceBowls.\(name)",
                nameKey: name,
                ingredients: [Ingredient(id: "mini.common", nameKey: "Common")],
                diets: Set(DietProfile.allCases),
                convenience: [],
                calorieReferenceID: nil
            ),
            pack: pack
        )
    }

    static let base = (0 ..< 5).map { bowl("b\($0)", pack: nil) }
    static let packed = bowl("pack", pack: .plantBased)
    static let all = base + [packed]
}

/// Selection with a pack (D198, D199). The hand arithmetic is in the individual tests; the rule
/// they pin is: index and modulus come from the array passed in, ownership only filters.
@Suite("Dish selection with packs", .tags(.unit, .domain, .critical))
struct PlantBasedPackSelectionTests {
    private static let packIDs: Set<String> = [
        "dish.burgers.lentil", "dish.pizza.marinara", "dish.tacos.mushroom",
        "dish.riceBowls.chickpea", "dish.tortilla.eggFree", "dish.pasta.garlicMushroom"
    ]

    private static func day(offset: Int, from start: Date) -> Date {
        TestCalendar.madrid.date(byAdding: .day, value: offset, to: start) ?? .distantPast
    }

    private func select(
        _ entries: [CatalogueEntry],
        owning packs: Set<CataloguePack>,
        category: DinnerCategory = .balanced,
        profile: DietProfile = .omnivore,
        on date: Date
    ) -> DishSelectionResult? {
        DishSelection.select(
            from: entries,
            ownedPacks: packs,
            request: DishSelectionRequest(category: category, constraints: DietaryConstraints(profile: profile)),
            on: date,
            calendar: TestCalendar.madrid
        )
    }

    private func ownerPicks(category: DinnerCategory, from start: Date) -> [DishSelectionResult] {
        (0 ..< 66).compactMap { offset in
            select(
                DishCatalogue.allEntries,
                owning: [.plantBased],
                category: category,
                on: Self.day(offset: offset, from: start)
            )
        }
    }

    // MARK: - Free pool

    @Test("With no pack owned, no pack dish is ever recommended or offered as the alternative")
    func freePoolNeverContainsPackDishes() {
        // Given 66 consecutive days: two full turns of the 33-slot rotation, so every
        // entry's slot ranks first at least once in every category and diet
        // Catches: a filter that is missing, or inverted (keeping only owned packs).
        let start = TestCalendar.date(2026, 12, 19)
        for offset in 0 ..< 66 {
            let date = Self.day(offset: offset, from: start)
            for category in DinnerCategory.allCases {
                for profile in DietProfile.allCases {
                    let result = select(
                        DishCatalogue.allEntries, owning: [], category: category, profile: profile, on: date
                    )
                    guard let result else {
                        Issue.record("\(category) \(profile) offered nothing on day \(offset)")
                        continue
                    }
                    #expect(!Self.packIDs.contains(result.recommendation.id), "day \(offset)")
                    #expect(result.recommendation.pack == nil)
                    if let alternative = result.alternative {
                        #expect(!Self.packIDs.contains(alternative.id), "day \(offset)")
                        #expect(alternative.pack == nil)
                    }
                }
            }
        }
    }

    @Test("The default for ownedPacks is nothing owned")
    func defaultOwnershipIsFree() {
        // Catches: a default of every pack (D199: a caller that forgets cannot hand out paid dishes).
        let start = TestCalendar.date(2026, 12, 19)
        for offset in 0 ..< 66 {
            let result = DishSelection.select(
                from: DishCatalogue.allEntries,
                request: DishSelectionRequest(category: .treat, constraints: .unrestricted),
                on: Self.day(offset: offset, from: start),
                calendar: TestCalendar.madrid
            )
            #expect(result?.recommendation.pack == nil, "day \(offset)")
        }
    }

    // MARK: - Owner pool

    @Test("An owner is given pack dishes in Treat and Balanced, and none in Light")
    func ownerSeesPackDishesInProduction() {
        // Catches: ownedPacks being ignored (owner never sees a pack dish), which the free-pool
        // test alone could not distinguish from a correct filter.
        let start = TestCalendar.date(2026, 12, 19)
        for category in [DinnerCategory.treat, .balanced] {
            let picks = ownerPicks(category: category, from: start)
            #expect(picks.contains { Self.packIDs.contains($0.recommendation.id) }, "\(category)")
            #expect(picks.contains { $0.recommendation.pack == nil }, "\(category)")
        }
        let light = ownerPicks(category: .light, from: start)
        #expect(light.allSatisfy { $0.recommendation.pack == nil })
    }

    @Test("The pack dish wins exactly on the night its own slot ranks first")
    func packDishWinsOnItsOwnSlot() throws {
        // Hand arithmetic. rotatedIndex = (index - days % count) mod count, lowest wins ties.
        // days = local days from 1 Jan 2001: 25 years x 365 + 6 leap days (2004, 08, 12, 16,
        // 20, 24) = 9131 to 1 Jan 2026; + 243 (Jan..Aug) + 21 = 9395 to 22 Sep 2026.
        // 9395 mod 6 = 5 (6 x 1565 = 9390). Pack index 5 -> (5 - 5) mod 6 = 0: ranks first.
        // Base index i -> (i - 5) mod 6 = i + 1, so b0 ranks next (1), then b1 (2).
        let date = TestCalendar.date(2026, 9, 22)

        let owner = try #require(select(PackMini.all, owning: [.plantBased], on: date))
        let free = try #require(select(PackMini.all, owning: [], on: date))

        // Then the owner gets the pack dish, with the base dish ranked next as alternative
        #expect(owner.recommendation.id == PackMini.packed.id)
        #expect(owner.alternative?.id == PackMini.base[0].id)
        // And the free person gets exactly the base dish ranked next, b1 behind it. Catches an
        // owner pick that leaks into the free pool or an alternative that skips a rank
        #expect(free.recommendation.id == PackMini.base[0].id)
        #expect(free.alternative?.id == PackMini.base[1].id)
    }

    @Test("Base dishes keep their slots whether or not the pack is owned")
    func baseOrderIsIndependentOfOwnership() throws {
        // Six consecutive days from 20 Sep 2026 (days mod 6 = 3, 4, 5, 0, 1, 2 — see above, 20
        // Sep is 9393, 9393 mod 6 = 3). Base b_i ranks first when days mod 6 = i; on 5 nobody
        // among base has rotation 0, b0 (rotation 1) leads. Hand-written expectations:
        let start = TestCalendar.date(2026, 9, 20)
        let b = PackMini.base
        let expectedFree = [b[3], b[4], b[0], b[0], b[1], b[2]].map(\.id)
        let expectedOwner = [b[3].id, b[4].id, PackMini.packed.id, b[0].id, b[1].id, b[2].id]

        var free: [String] = []
        var owner: [String] = []
        for offset in 0 ..< 6 {
            let date = Self.day(offset: offset, from: start)
            free.append(try #require(select(PackMini.all, owning: [], on: date)).recommendation.id)
            owner.append(try #require(select(PackMini.all, owning: [.plantBased], on: date)).recommendation.id)
        }

        // Catches: a pack that shifts base indices (owner and free would disagree on a base
        // night), and a filter that always drops the pack (owner list would equal the free list)
        #expect(free == expectedFree)
        #expect(owner == expectedOwner)
    }

    @Test("The modulus comes from the array passed in, not from the entitled pool")
    func modulusIsTheFullArrayCount() throws {
        // 23 Sep 2026 is day 9396. Modulus 6 (the array): 9396 mod 6 = 0, so b0 has rotation 0
        // and leads. Modulus 5 (the free pool re-counted): 9396 mod 5 = 1, so b1 would lead.
        // Catches: counting candidates (or the entitled pool) instead of the array (D198).
        let date = TestCalendar.date(2026, 9, 23)
        let free = try #require(select(PackMini.all, owning: [], on: date))
        #expect(free.recommendation.id == PackMini.base[0].id)
    }
}
