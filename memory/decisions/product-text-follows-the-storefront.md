---
title: Product names and descriptions follow the storefront, not the device language
tags: [foodge, storekit, localization, purchases]
date: 2026-12-09
ledger: D184, D191
---

# Product text follows the storefront

`ProductView` text comes from `Product.displayName` and `Product.description`. Apple's
documentation for both says: *"The storefront of the device determines the language … not the
preferred language set on the device."*

So a Spanish-language iPhone on the US App Store shows the English bribe names inside an otherwise
Spanish jar. That is Apple's design, not a missing translation. App Store Connect holds `en-US` and
`es-ES` for all four products (WU-30-I readback, 2 Dec 2026). `Foodge.storekit` uses the USA
storefront, so the simulator shows English.

To see the Spanish text locally, change `Foodge.storekit`'s Editor ▸ Default Storefront to Spain
(and Default Localization to `es_ES`). Revert that before committing.

Copy changes to the products must be made in two places: App Store Connect
(`asc iap versions localizations update`, then read back) and `Foodge.storekit` (D184). D191 changed
the bribe descriptions to *The judge smiles more. The verdict stays the same.* /
*El juez sonríe más. El veredicto no cambia.*
