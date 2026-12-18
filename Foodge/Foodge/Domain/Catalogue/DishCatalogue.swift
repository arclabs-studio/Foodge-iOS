//
//  DishCatalogue.swift
//  Foodge
//
//  Created by ARC Labs Studio on 20/09/2026.
//

import Foundation

/// The nine-family dish catalogue that stands behind every recommendation: 27 base variants, plus
/// the variants of every shipped pack (D197).
///
/// A pure Domain constant, not a protocol with a `Data/` implementation (D36): nothing here
/// does I/O, so there is no seam that needs faking and no runtime decode path for something
/// that is really a compile-time guarantee about diet sets.
enum DishCatalogue {
    /// Bumped whenever a variant, ingredient or diet set changes, so a saved case always says
    /// which catalogue produced its dish. Persisted with the case on Day 21.
    static let version = "1.1.0"

    /// The nine dishes, in `DishFamily.allCases` order.
    static let dishes: [Dish] = [
        burgers, pizza, tacos, riceBowls, tortilla, pasta, lentilSalad, vegetableSoup, vegetableWraps,
    ]

    /// The 27 base variants flattened to their family, in family order and then variant order.
    /// Every one is free; pack variants are in ``packEntries`` (D197).
    static let entries: [CatalogueEntry] = dishes.flatMap { dish in
        dish.variants.map { CatalogueEntry(family: dish.family, variant: $0) }
    }

    /// Every pack's variants, in `CataloguePack.allCases` order.
    static let packEntries: [CatalogueEntry] = CataloguePack.allCases.flatMap { pack in
        switch pack {
        case .plantBased: plantBasedPack
        }
    }

    /// The full catalogue: the base entries followed by every pack's, owned or not. Packs are
    /// appended, never interleaved, so a base entry keeps its index when a pack ships (D197).
    /// This is the array selection ranks over, so the rotation modulus is its count (D170, D198).
    static let allEntries: [CatalogueEntry] = entries + packEntries

    /// Every ingredient the base catalogue uses, de-duplicated, in first-appearance order.
    static let ingredients: [Ingredient] = distinctIngredients(of: entries)

    /// Every ingredient the full catalogue uses, de-duplicated, in first-appearance order.
    static let allIngredients: [Ingredient] = distinctIngredients(of: allEntries)

    /// Searches the full catalogue, so a pack's ingredient resolves whether or not it is owned.
    static func ingredient(id: String) -> Ingredient? {
        allIngredients.first { $0.id == id }
    }

    private static func distinctIngredients(of entries: [CatalogueEntry]) -> [Ingredient] {
        var seen = Set<Ingredient>()
        var ordered: [Ingredient] = []
        for entry in entries {
            for ingredient in entry.variant.ingredients where !seen.contains(ingredient) {
                seen.insert(ingredient)
                ordered.append(ingredient)
            }
        }
        return ordered
    }

    /// The entry for one variant id, or `nil` when a catalogue version has since renamed or
    /// removed it — the same "stored ids outlive the live catalogue" reasoning
    /// ``RecentDishSelection``/``PersistedDishOutcome`` already establish.
    ///
    /// Searches the full catalogue, never the entitled pool: a pack dish named in a past verdict
    /// keeps its name after a refund (D168).
    static func entry(id: String) -> CatalogueEntry? {
        allEntries.first { $0.id == id }
    }
}

/// One variant together with the family it belongs to — `DishVariant` alone cannot answer
/// "is this a favourite?" or "does it match the craving?".
///
/// Stores no catalogue index: the ordered ``DishCatalogue/allEntries`` array already carries it,
/// and a selector derives it with `enumerated()` before filtering.
struct CatalogueEntry: Hashable, Sendable, Identifiable {
    let family: DishFamily
    let variant: DishVariant
    /// The pack this variant belongs to, or `nil` for a base variant everyone has (D197).
    let pack: CataloguePack?

    init(family: DishFamily, variant: DishVariant, pack: CataloguePack? = nil) {
        self.family = family
        self.variant = variant
        self.pack = pack
    }

    var id: String {
        variant.id
    }

    var category: DinnerCategory {
        family.category
    }
}
