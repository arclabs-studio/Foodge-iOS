> Status: executed 19 Dec 2026 on the owner's go-ahead; D197–D199 are in the ledger. Built and gated (0 warnings, 795/795), **not closed**: renders, `arc-audit-accessibility` and the owner's hand walk are owed — see the WU-30-F evidence in `docs/implementation-tasks.md`. Departures: DESIGN.md has no catalogue section, so the pack rule is in CLAUDE.md; the expected 27 → 33 test breakage did not occur.

# WU-30-F — First catalogue pack: plant-based

## Context

Foodge+ already advertises "Plant-based dishes — More dishes in the pool. You still never pick."
(`FoodgeFeature+DisplayName.swift`), and `FoodgeFeature.plantBasedPack` exists, but the catalogue has
no pack at all: buying Foodge+ changes nothing about dinner. This unit ships the pack (D156, D166).

Owner decisions taken on 19 Dec 2026:

- **Six variants**, one in each Treat and Balanced family (burgers, pizza, tacos, rice bowls,
  tortilla, pasta). All vegan, existing family artwork, no new family. Light is untouched (D167
  allows a partial pack).
- **Reading of D170:** base dishes keep the same rotation slot whether or not Foodge+ is owned. A
  pack dish has its own slot and wins on the nights that slot ranks first. A refund returns exactly
  the free picks. A saved verdict is never re-picked.

Target: Xcode 27, Swift 6 language mode, iOS 26.0 minimum. **No schema change, no new UI, no new
artwork.** WU-30-D stays open until the owner's walk on or after 23 Dec 2026; this unit starts no
code before the owner says so.

## Rules (new decisions, next free numbers after D196)

- **D197 Pack membership.** A catalogue entry is base or belongs to one `CataloguePack`. The full
  catalogue is the base entries followed by every pack's entries, so base indices never change.
  The entitled pool is base plus the packs the person owns. Name lookup uses the full catalogue,
  so a past pack dish still shows its name after a refund (D168).
- **D198 What D170 means.** Rotation index and modulus come from the full catalogue, owned or not.
  Base dishes therefore never reorder among themselves on a purchase or a refund. An owner's pick
  can differ from a free user's only on nights a pack dish ranks first. Shipping the pack changes
  the modulus from 27 to 33 once, for everyone, at release.
- **D199 Free by default.** `DishSelection` and `TodayViewModel` treat the person as owning no pack
  until told otherwise. A verdict requested before the entitlement arrives uses the base pool.

The six dishes (names, ingredients, EN + ES) are **owner copy**, proposed in step 2 and approved
before they are written. Spanish follows D119.

## Implementation

Steps in order. Each closes on `foodge-verify` green before the next.

0. **Persist and branch.** Copy this plan to `docs/migrations/2026-12-19-wu-30-f-plant-based-pack.md`,
   write D197–D199 into the ledger and a note in `memory/decisions/`, branch
   `feature/WU-30-F-plant-based-pack` from `develop`.

1. **Domain model, tests first (`arc-test-engineer`).**
   - New `Domain/Entities/CataloguePack.swift`: `enum CataloguePack: String, CaseIterable, Sendable`
     with `case plantBased` and `var feature: FoodgeFeature`.
   - `Domain/Catalogue/DishCatalogue.swift`: `CatalogueEntry` gains `let pack: CataloguePack?`
     (default `nil` in its initializer, so existing call sites and tests compile unchanged).
     **`entries` stays the 27 base entries.** Add `packEntries` and `allEntries` (`entries` +
     `packEntries`), and `allIngredients`. `entry(id:)` searches `allEntries`.
   - `Domain/Entities/Entitlements.swift`: `var ownedPacks: Set<CataloguePack>`, from `owns(_:)`.
   - Reason for keeping `entries` as base: the existing count tests (27 entries, 3 per family, 44
     ingredients, vegan counts 3 / 2 / 6) stay valid and untouched, and D167 needs "base alone"
     as a named thing anyway.

2. **Copy.** Propose six variants with ingredients, EN + ES. Owner approves. Names enter the
   catalogue with `StringCatalogEdit` only. New `Domain/Catalogue/DishCatalogue+PlantBasedPack.swift`
   holds the variants; new ingredients go in `Ingredient+Catalogue.swift`.
   `DishCatalogue.version` becomes `1.1.0`.

3. **Selection (D198, D199), tests first.**
   - `Domain/UseCases/DishSelection.swift`: `select(from:ownedPacks:request:on:calendar:)`, with
     `ownedPacks` defaulting to `[]`. Index and `catalogueCount` still come from the array passed
     in; one more filter keeps an entry when `pack == nil` or the pack is owned.
     `rotatedIndex` is unchanged.

4. **Wiring.**
   - `Presentation/Features/Settings/FoodgePlusViewModel.swift`: expose `ownedPacks`, set in
     `apply` beside `ownsPlus`.
   - `Presentation/Features/Today/TodayViewModel.swift`: `setOwnedPacks(_:)` (free by default, same
     shape as `HistoryViewModel.setCaseFileOwned`), and `finish` calls
     `select(from: DishCatalogue.allEntries, ownedPacks: ownedPacks, …)`.
   - `Presentation/Features/Today/TodayFlowView.swift`: relay with
     `.onChange(of: foodgePlus.ownedPacks, initial: true)`, as `HistoryFlowView` does.
   - Nothing else changes: artwork is per family (`DishFamily+Artwork.swift`), and
     `DishCatalogue.displayName(forVariantID:)` already goes through `entry(id:)`.
     `DemonstrationEntitlements` already grants every feature, so demonstrations get the pack (D169).

5. **Docs.** `DESIGN.md` catalogue section, ledger evidence as real numbers, session note.

## Tests (written before the code, each with what it catches)

- Pack shape: six entries, one per Treat and Balanced family, none in Light; every one eats for
  all three diet profiles; ids unique across `allEntries` and prefixed `dish.`; `allEntries` starts
  with `entries` in the same order (base indices stable). Oracle: a hand-written table.
- Animal products: the hand-written ingredient table in `DishCatalogueTests` extended to the new
  ingredients in a **new** test; no pack variant may contain one.
- Free pool: `select` over `allEntries` with no pack owned never returns a pack entry, and still
  returns a dish for every category and diet profile (catches a filter that drops base dishes).
- Owner pool: on a hand-built mini catalogue (five base, one pack) and a fixed date, the pack entry
  wins where its slot ranks first, with the expected slot computed by hand for modulus 6.
- Base order: for the same mini catalogue, base entries rank in the same order with and without
  the pack owned.
- Refund: through `TodayViewModel`, own → pick → disown → the pick equals the free pick.
- Name lookup: a pack id resolves to its name with nothing owned.
- Localization: every pack name and new ingredient ships a Spanish string (new test over
  `allEntries`, same built-bundle oracle as `CatalogueNameLocalizationTests`).

**Stated limits.** "Base + pack still serves every diet" cannot fail once the base test passes,
because adding candidates never empties a category; it is not written as a separate test, and the
ledger will say so against D167. **Expected breakage to report, not to fix silently:** tests that
pin a specific pick on the production catalogue (`TodayViewModelTests`,
`DemonstrationScenarioOutcomeTests`) may fail because the modulus moves from 27 to 33. That is
D198's one-time shift; any changed expectation needs the owner's approval first.

## Out of scope

New families or artwork, a per-pack toggle, any label on the verdict saying a dish is from the
pack, Light variants, the widget, `kilocalorieRange` (it does not exist in code), schema changes.

## Verification

- `foodge-verify`: `BuildProject` (for testing), `GetBuildLog` at `error` and `warning` (zero of
  each), `RunAllTests`; counts in the ledger.
- `RenderPreview`, serially: `VerdictDishSection` and `HistoryCaseRow` with the longest new Spanish
  name, light and dark, AX5.
- Built product: confirm the six Spanish names are in the built `es.lproj` (D26).
- Hand walk by the owner (device sessions do not work in this Xcode): demonstration mode until a
  pack dish appears; then, outside demonstration, refund Foodge+ and reopen that case — the name
  still shows.
- Agents, each asked to *"check whether each test could actually fail, and whether any comment,
  doc or ledger entry claims more than the code does"*: `arc-test-engineer` (before steps 1 and 3),
  `arc-verify-ui`, `arc-audit-accessibility`, `arc-constitution-review`. One BLOCKER and the unit
  does not close.
