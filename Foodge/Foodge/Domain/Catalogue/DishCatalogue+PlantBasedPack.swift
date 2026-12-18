//
//  DishCatalogue+PlantBasedPack.swift
//  Foodge
//
//  Created by ARC Labs Studio on 19/12/2026.
//

import Foundation

extension DishCatalogue {
    /// The plant-based pack: one vegan variant in each Treat and Balanced family, in family order.
    /// Light is untouched — a pack may be partial (D167). Names and ingredients are owner copy,
    /// approved on 19 Dec 2026.
    static let plantBasedPack: [CatalogueEntry] = [
        CatalogueEntry(
            family: .burgers,
            variant: DishVariant(
                id: "dish.burgers.lentil",
                nameKey: "Lentil burger",
                ingredients: [.cookedLentils, .burgerBun, .lettuce, .tomato, .onion],
                diets: [.omnivore, .vegetarian, .vegan],
                convenience: [.quick],
                calorieReferenceID: nil
            ),
            pack: .plantBased
        ),
        CatalogueEntry(
            family: .pizza,
            variant: DishVariant(
                id: "dish.pizza.marinara",
                nameKey: "Marinara pizza with olives",
                ingredients: [.pizzaBase, .tomatoSauce, .garlic, .olive, .basil],
                diets: [.omnivore, .vegetarian, .vegan],
                convenience: [.quick, .leftoversFriendly],
                calorieReferenceID: nil
            ),
            pack: .plantBased
        ),
        CatalogueEntry(
            family: .tacos,
            variant: DishVariant(
                id: "dish.tacos.mushroom",
                nameKey: "Mushroom tacos",
                ingredients: [.cornTortilla, .mushroom, .onion, .avocado, .coriander, .lime],
                diets: [.omnivore, .vegetarian, .vegan],
                convenience: [.quick, .onePan],
                calorieReferenceID: nil
            ),
            pack: .plantBased
        ),
        CatalogueEntry(
            family: .riceBowls,
            variant: DishVariant(
                id: "dish.riceBowls.chickpea",
                nameKey: "Chickpea rice bowl",
                ingredients: [.rice, .chickpeas, .spinach, .bellPepper, .soySauce],
                diets: [.omnivore, .vegetarian, .vegan],
                convenience: [.onePan, .leftoversFriendly],
                calorieReferenceID: nil
            ),
            pack: .plantBased
        ),
        CatalogueEntry(
            family: .tortilla,
            variant: DishVariant(
                id: "dish.tortilla.eggFree",
                nameKey: "Egg-free potato tortilla",
                ingredients: [.chickpeaFlour, .potato, .onion, .oliveOil],
                diets: [.omnivore, .vegetarian, .vegan],
                convenience: [.onePan, .leftoversFriendly],
                calorieReferenceID: nil
            ),
            pack: .plantBased
        ),
        CatalogueEntry(
            family: .pasta,
            variant: DishVariant(
                id: "dish.pasta.garlicMushroom",
                nameKey: "Pasta with garlic mushrooms",
                ingredients: [.pasta, .mushroom, .garlic, .oliveOil, .spinach],
                diets: [.omnivore, .vegetarian, .vegan],
                convenience: [.quick, .onePan, .leftoversFriendly],
                calorieReferenceID: nil
            ),
            pack: .plantBased
        )
    ]
}
