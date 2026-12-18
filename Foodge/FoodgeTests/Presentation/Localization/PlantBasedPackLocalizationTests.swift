//
//  PlantBasedPackLocalizationTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 19/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// The pack's names against the **built** `es.lproj`, the same oracle as
/// `CatalogueNameLocalizationTests` (D26), extended over the full catalogue including the pack.
/// That older suite stays on the base entries, so it cannot see a missing pack translation.
@Suite("Plant-based pack localization", .tags(.integration, .critical))
struct PlantBasedPackLocalizationTests {
    private static let spanishStrings: [String: String] = {
        guard
            let lprojURL = Bundle.main.url(forResource: "es", withExtension: "lproj"),
            let dictionary = NSDictionary(
                contentsOf: lprojURL.appendingPathComponent("Localizable.strings")
            ) as? [String: String]
        else {
            return [:]
        }
        return dictionary
    }()

    private static let spanish = Locale(identifier: "es")

    /// The owner-approved Spanish copy (D119), hand-written: English key, Spanish string.
    private static let approvedSpanish: [(english: String, spanish: String)] = [
        ("Lentil burger", "Hamburguesa de lentejas"),
        ("Marinara pizza with olives", "Pizza marinara con aceitunas"),
        ("Mushroom tacos", "Tacos de champiñones"),
        ("Chickpea rice bowl", "Bol de arroz con garbanzos"),
        ("Egg-free potato tortilla", "Tortilla de patatas sin huevo"),
        ("Pasta with garlic mushrooms", "Pasta con champiñones al ajillo"),
        ("Chickpea flour", "Harina de garbanzo")
    ]

    @Test("Every name in the full catalogue ships a Spanish string")
    func everyNameInTheFullCatalogueShipsASpanishString() throws {
        // Catches: a pack name or the new ingredient added to the catalogue without a
        // translation (a Spanish user would read English).
        try #require(!Self.spanishStrings.isEmpty, "es.lproj/Localizable.strings could not be read")

        for key in DishCatalogue.allIngredients.map(\.nameKey) + DishCatalogue.allEntries.map(\.variant.nameKey) {
            #expect(Self.spanishStrings[key] != nil, "\"\(key)\" has no Spanish translation shipped")
        }
    }

    @Test("Dynamic resolution of every full-catalogue name equals the shipped value")
    func dynamicResolutionMatchesTheShippedValueForThePack() throws {
        // Catches: a pack name resolved through an interpolation that never reaches the table.
        for ingredient in DishCatalogue.allIngredients {
            let expected = try #require(Self.spanishStrings[ingredient.nameKey])
            #expect(ingredient.localizedName(in: Self.spanish) == expected)
        }
        for entry in DishCatalogue.allEntries {
            let expected = try #require(Self.spanishStrings[entry.variant.nameKey])
            #expect(entry.variant.localizedName(in: Self.spanish) == expected)
        }
    }

    @Test("The seven approved Spanish strings are shipped exactly")
    func approvedSpanishStringsAreShippedLiterally() throws {
        // Catches: a typo, a re-translation, or *comida trampa*-style drift from the copy the
        // owner approved. The expected strings are literals here, not read from the catalogue.
        try #require(!Self.spanishStrings.isEmpty, "es.lproj/Localizable.strings could not be read")

        for pair in Self.approvedSpanish {
            #expect(Self.spanishStrings[pair.english] == pair.spanish, "\"\(pair.english)\"")
        }
    }

    @Test("Each approved English name is the nameKey of a catalogue entry or ingredient")
    func approvedNamesAreWiredToTheCatalogue() {
        // Catches: the strings shipping while the catalogue uses a different key, so the
        // shipped Spanish is never looked up.
        let keys = Set(DishCatalogue.allIngredients.map(\.nameKey) + DishCatalogue.allEntries.map(\.variant.nameKey))
        for pair in Self.approvedSpanish {
            #expect(keys.contains(pair.english), "\"\(pair.english)\"")
        }
    }
}
