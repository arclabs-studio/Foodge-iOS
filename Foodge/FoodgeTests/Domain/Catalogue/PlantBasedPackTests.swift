//
//  PlantBasedPackTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 19/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// Pins the plant-based pack (WU-30-F, D197) against a hand-written table of the six dishes the
/// owner approved. Nothing here derives an expectation from `DishCatalogue.packEntries`: the
/// table below is the answer key, and the catalogue is what is checked against it.
@Suite("Plant-based pack", .tags(.unit, .domain, .critical))
struct PlantBasedPackTests {
    /// The owner-approved pack, in family order. `id`, `family`, English `nameKey` and ingredient
    /// ids are literals on purpose.
    private struct Approved {
        let id: String
        let family: DishFamily
        let nameKey: String
        let ingredientIDs: [String]
    }

    private static let approved: [Approved] = [
        Approved(
            id: "dish.burgers.lentil", family: .burgers, nameKey: "Lentil burger",
            ingredientIDs: ["cookedLentils", "burgerBun", "lettuce", "tomato", "onion"]
        ),
        Approved(
            id: "dish.pizza.marinara", family: .pizza, nameKey: "Marinara pizza with olives",
            ingredientIDs: ["pizzaBase", "tomatoSauce", "garlic", "olive", "basil"]
        ),
        Approved(
            id: "dish.tacos.mushroom", family: .tacos, nameKey: "Mushroom tacos",
            ingredientIDs: ["cornTortilla", "mushroom", "onion", "avocado", "coriander", "lime"]
        ),
        Approved(
            id: "dish.riceBowls.chickpea", family: .riceBowls, nameKey: "Chickpea rice bowl",
            ingredientIDs: ["rice", "chickpeas", "spinach", "bellPepper", "soySauce"]
        ),
        Approved(
            id: "dish.tortilla.eggFree", family: .tortilla, nameKey: "Egg-free potato tortilla",
            ingredientIDs: ["chickpeaFlour", "potato", "onion", "oliveOil"]
        ),
        Approved(
            id: "dish.pasta.garlicMushroom", family: .pasta, nameKey: "Pasta with garlic mushrooms",
            ingredientIDs: ["pasta", "mushroom", "garlic", "oliveOil", "spinach"]
        )
    ]

    // MARK: - Shape

    @Test("The pack is exactly the six approved dishes, in table order")
    func packMatchesTheApprovedTable() {
        // Catches: a missing, extra, renamed, re-ordered or mis-ingredient'd dish.
        let entries = DishCatalogue.packEntries

        #expect(entries.map(\.id) == Self.approved.map(\.id))
        #expect(entries.map(\.family) == Self.approved.map(\.family))
        #expect(entries.map(\.variant.nameKey) == Self.approved.map(\.nameKey))
        for (entry, expected) in zip(entries, Self.approved) {
            let ids = entry.variant.ingredients.map(\.id)
            #expect(ids == expected.ingredientIDs.map { "ingredient.\($0)" }, "\(entry.id)")
        }
    }

    @Test("One dish in each Treat and Balanced family and none in Light")
    func packCoversTreatAndBalancedOnly() {
        // Catches: a Light dish sneaking in, or two dishes in one family.
        let categories = DishCatalogue.packEntries.map(\.category)

        #expect(categories.filter { $0 == .treat }.count == 3)
        #expect(categories.filter { $0 == .balanced }.count == 3)
        #expect(!categories.contains(.light))
        #expect(Set(DishCatalogue.packEntries.map(\.family)).count == 6)
    }

    @Test("Every pack dish serves all three diet profiles")
    func everyPackDishServesEveryDiet() {
        // Catches: a pack variant declared omnivore-only or vegetarian-only.
        for entry in DishCatalogue.packEntries {
            #expect(entry.variant.diets == Set(DietProfile.allCases), "\(entry.id)")
        }
    }

    @Test("Every pack entry is tagged plantBased and no base entry belongs to a pack")
    func packTagging() {
        // Catches: pack entries left with `pack == nil` (they would join the free pool), or a
        // base entry accidentally tagged (it would vanish from the free pool).
        #expect(DishCatalogue.packEntries.count == 6)
        for entry in DishCatalogue.packEntries {
            #expect(entry.pack == .plantBased, "\(entry.id)")
        }
        #expect(DishCatalogue.entries.count == 27)
        for entry in DishCatalogue.entries {
            #expect(entry.pack == nil, "\(entry.id)")
        }
    }

    @Test("allEntries is the 27 base entries in order followed by the six pack entries")
    func allEntriesAppendsThePack() {
        // Catches: interleaving the pack inside a family, which moves every later base index
        // (D197) and so reorders base dishes at release.
        let all = DishCatalogue.allEntries

        #expect(all.count == 33)
        #expect(Array(all.prefix(27)).map(\.id) == DishCatalogue.entries.map(\.id))
        #expect(Array(all.suffix(6)).map(\.id) == Self.approved.map(\.id))
    }

    @Test("Ids are unique across the whole catalogue and start with dish.")
    func idsAreUniqueAcrossAllEntries() {
        // Catches: a pack id colliding with a base id (lookup by id would return the wrong one).
        let ids = DishCatalogue.allEntries.map(\.id)

        #expect(Set(ids).count == ids.count)
        for id in ids {
            #expect(id.hasPrefix("dish."), Comment(rawValue: id))
        }
    }

    @Test("allIngredients is the 44 base ingredients plus Chickpea flour, de-duplicated")
    func allIngredientsAddsOnlyChickpeaFlour() throws {
        // Catches: forgetting to add the new ingredient to the full list, listing shared
        // ingredients (onion, mushroom...) twice, or reordering the base list.
        let all = DishCatalogue.allIngredients

        #expect(DishCatalogue.ingredients.count == 44)
        #expect(all.count == 45)
        #expect(Set(all.map(\.id)).count == 45)
        #expect(Array(all.prefix(44)).map(\.id) == DishCatalogue.ingredients.map(\.id))
        let flour = try #require(all.last)
        #expect(flour.id == "ingredient.chickpeaFlour")
        #expect(flour.nameKey == "Chickpea flour")
    }

    @Test("Ingredient lookup finds the pack's new ingredient")
    func ingredientLookupSearchesTheFullCatalogue() throws {
        // Catches: `ingredient(id:)` still searching only the base list.
        let flour = try #require(DishCatalogue.ingredient(id: "ingredient.chickpeaFlour"))
        #expect(flour.nameKey == "Chickpea flour")
    }

    // MARK: - Pack and entitlements

    @Test("The plant-based pack is unlocked by the plantBasedPack feature")
    func packFeature() {
        // Catches: mapping the pack to a different Foodge+ feature.
        #expect(CataloguePack.plantBased.feature == .plantBasedPack)
    }

    @Test("A free person owns no pack; owning the feature owns the pack")
    func entitlementsOwnedPacks() {
        // Catches: ownedPacks always empty, always full, or keyed on another feature.
        let everythingButThePack = Set(FoodgeFeature.allCases).subtracting([.plantBasedPack])

        #expect(Entitlements.free.ownedPacks.isEmpty)
        #expect(Entitlements.foodgePlus.ownedPacks == [.plantBased])
        #expect(Entitlements(features: [.plantBasedPack], bribes: []).ownedPacks == [.plantBased])
        #expect(Entitlements(features: everythingButThePack, bribes: []).ownedPacks.isEmpty)
    }

    // MARK: - Name lookup (D168)

    @Test("Every pack dish resolves by id with nothing owned, and has a real display name")
    func packNamesResolveWithoutOwnership() throws {
        // Catches: `entry(id:)` searching only base entries, so a past pack dish in History
        // would show its raw id after a refund. Locale-agnostic: the name is one of the two
        // hand-written strings, never the id.
        let spanish = [
            "dish.burgers.lentil": "Hamburguesa de lentejas",
            "dish.pizza.marinara": "Pizza marinara con aceitunas",
            "dish.tacos.mushroom": "Tacos de champiñones",
            "dish.riceBowls.chickpea": "Bol de arroz con garbanzos",
            "dish.tortilla.eggFree": "Tortilla de patatas sin huevo",
            "dish.pasta.garlicMushroom": "Pasta con champiñones al ajillo"
        ]
        for expected in Self.approved {
            let entry = try #require(DishCatalogue.entry(id: expected.id))
            #expect(entry.pack == .plantBased)

            let name = DishCatalogue.displayName(forVariantID: expected.id)
            #expect(name != expected.id)
            let spanishName = try #require(spanish[expected.id])
            let allowed = [expected.nameKey, spanishName]
            #expect(allowed.contains(name), "\(expected.id) showed \"\(name)\"")
        }
    }

    // MARK: - Animal products (independent oracle, new for the pack)

    /// Hand-written, by ingredient id, from what each ingredient is in the real world. This is
    /// the existing meat / fish / egg-or-dairy judgement restated as ids, plus the one new
    /// judgement: chickpea flour is a plant, not an egg substitute made of egg.
    private static let animalIngredientIDs: Set<String> = [
        "ingredient.beefPatty", "ingredient.beefMince", "ingredient.chickenBreast", "ingredient.chorizo",
        "ingredient.prawns", "ingredient.salmon", "ingredient.tuna",
        "ingredient.egg", "ingredient.mayonnaise", "ingredient.mozzarella",
        "ingredient.parmesan", "ingredient.feta", "ingredient.halloumi"
    ]

    @Test("No pack dish contains an animal ingredient, so each is genuinely vegan")
    func packDishesContainNoAnimalProducts() {
        // Catches: an egg, cheese or meat slipping into a dish that declares every diet. The
        // ceiling is computed from the hand table above, not from the declared diets.
        for entry in DishCatalogue.packEntries {
            let animal = entry.variant.ingredients.map(\.id).filter(Self.animalIngredientIDs.contains)
            #expect(animal.isEmpty, "\(entry.id) contains \(animal)")
        }
    }

    @Test("A pack dish's declared diets equal the ceiling its ingredients allow")
    func packDietsMatchTheCeiling() {
        // Catches: a pack dish that declares fewer diets than its plant ingredients allow
        // (it would be hidden from vegans), recomputed independently of the declaration.
        for entry in DishCatalogue.packEntries {
            let hasAnimal = entry.variant.ingredients.contains { Self.animalIngredientIDs.contains($0.id) }
            let ceiling: Set<DietProfile> = hasAnimal ? [.omnivore] : Set(DietProfile.allCases)
            #expect(entry.variant.diets == ceiling, "\(entry.id)")
        }
    }
}
