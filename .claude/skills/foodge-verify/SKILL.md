---
name: foodge-verify
description: Use when closing any Foodge work unit, or whenever asked to build, test, or confirm Foodge is green. Encodes the exact Xcode MCP sequence that proves a zero-warning build and green tests, including the two calls that are easy to skip and the traps that have already cost this project time.
---

# Foodge verification

Project-only. The definition of done for a Foodge work unit is **zero-warning build + green
tests + (for UI) visual verification**. This is the sequence that proves it.

## The gate

Run in order. Stop at the first failure and fix it before continuing.

```
1. mcp__xcode__BuildProject        { buildForTesting: true }
2. mcp__xcode__GetBuildLog         { severity: "warning" }        ← MUST be a separate call
3. mcp__xcode__RunSomeTests        { tests: [ …the suites… ] }
```

**Step 2 is the one that gets skipped.** `GetBuildLog` defaults to `severity: "error"`, so a
log that looks clean proves nothing about warnings. `SWIFT_TREAT_WARNINGS_AS_ERRORS = YES` means
a warning would fail the build anyway — but the explicit check is what makes "zero warnings" a
claim backed by evidence rather than an assumption. `totalFound: 0` is the evidence.

## Current suites

```json
[
  {"targetName": "FoodgeTests", "testIdentifier": "AppLaunchEntitlementsTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "BasalMetabolicRateTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "BodyBasicsTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "BribeCopyLocalizationTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "BribeStandingTierTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "CalorieProvenanceTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "CalorieReferenceCatalogueTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "CaseStoreRecentSelectionsTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "CaseStoreTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "CatalogueNameLocalizationTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "CheatMealAllowanceRuleTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "ContainerFactoryTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "CourtStandingTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "CourtStandingViewModelTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DeadlineNarratorTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DemonstrationEntitlementsTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DemonstrationEvidenceProviderTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DemonstrationScenarioCatalogueTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DemonstrationScenarioOutcomeTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DemonstrationSessionTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DinnerCategoryAppearanceTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DishCatalogueTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DishSelectionTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "DocketStreakTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "EnergyAllowanceGaugeTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "EvidenceWindowPlannerTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "FoodgePlusViewModelOwnedPacksTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "FoodgePlusViewModelTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "FoundationModelsNarratorTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "HealthEvidenceReaderTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "HistoryCaseFileStoreTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "HistoryMonthTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "HistoryViewModelTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "HistoryWindowTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "IntakeEstimateTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "JudgeQuipDeckTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "JudgeQuipLocalizationTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "JudgeReactionTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "LocalDayKeyTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "LocalReminderServiceTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "NarrationPromptTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "NarrationTemplateLocalizationTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "NarrationValidatorTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "OnboardingViewModelTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "PaletteContrastTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "PlantBasedPackLocalizationTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "PlantBasedPackSelectionTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "PlantBasedPackTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "PurchaseFailureCopyTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "PurchaseOutcomeTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "RestoreStateMessageTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "SavedRevisionLocalDayKeyTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "SettingsViewModelTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "ShareBandTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "SleepIntervalUnionTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "StoreKitEntitlementServiceTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "StoreProductIDTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "SymbolNameTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "TodayNarrationViewModelTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "TodayRevealViewModelTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "TodayViewModelPlantBasedPackTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "TodayViewModelTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "UIStringLocalizationTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "ValidatingNarratorTests"},
  {"targetName": "FoodgeTests", "testIdentifier": "VerdictRevealTests"}
]
```

These are **all 65 suites in the target as of WU-30-F** (`PlantBasedPackTests`, `PlantBasedPackSelectionTests`, `TodayViewModelPlantBasedPackTests`, `PlantBasedPackLocalizationTests` and `FoodgePlusViewModelOwnedPacksTests` added in WU-30-F; `CourtStandingTests`, `CourtStandingViewModelTests` and `JudgeQuipDeckTests` had landed in WU-32 without being listed; `RunAllTests` **795/795** on 19 Dec 2026). Before that, **57 suites as of WU-30-D** (`HistoryWindowTests`, `DocketStreakTests` and `HistoryCaseFileStoreTests` added in WU-30-D). Before that, **54 suites as of WU-30-C** (`BribeCopyLocalizationTests`, `BribeStandingTierTests`, `LocalDayKeyTests`, `SavedRevisionLocalDayKeyTests`, `PurchaseFailureCopyTests` and `PurchaseOutcomeTests` added in WU-30-C). Before that, **48 suites as of WU-30-B** (`FoodgePlusViewModelTests` and `RestoreStateMessageTests` added in WU-30-B). Before that, **46 suites as of WU-30-A** (`StoreKitEntitlementServiceTests`, `DemonstrationEntitlementsTests`, `StoreProductIDTests` and `AppLaunchEntitlementsTests` added in WU-30-A; `EnergyAllowanceGaugeTests`, `HistoryMonthTests`, `ShareBandTests` and `SymbolNameTests` had landed earlier without being listed). Before that, the list held **37 suites as of WU-29-D** (`JudgeQuipLocalizationTests` and `JudgeReactionTests` added in WU-29-B, `TodayRevealViewModelTests`, `DinnerCategoryAppearanceTests` and `VerdictRevealTests` in WU-29-D) (`grep -rhoE '^(struct|final class) [A-Za-z]+Tests'`). `TodayAppealViewModelTests` and
`IngredientOrderingTests` left with the appeal and the exclusions (D141); `DinnerCategoryRuleTests`
and `ActivityBaselineCalculatorTests` left with the baseline engine (WU-EB Pass B). Naming any of
them makes `RunSomeTests` fail on an identifier that no longer exists.

`RunAllTests` reported **297 tests, 297 passed** on 27 Sep 2026 (WU-28-C), on `iPhone 18 Pro`, and
the runner answered in well under the 120 s tool window — the wedge WU-27-A hit is not permanent, so
try the runner before falling back to ⌘U. Do not compare 297 to `GetTestList`'s function count: a
*run* expands every argument of a parameterized `@Test` while the *list* counts functions.
`RunAllTests` is no longer a wider net than this list — the XCTest UI bundle was removed in WU-25-A
(D2). Add new suites here as they land.

## Destination

Tests and previews run on **iPhone 17 Pro (27.0)**. Switch with
`XcodeSwitchRunDestination { displayTitle: "iPhone 17 Pro (27.0)" }`.

Switch to `iPhone de CR` only for a real device run, and switch back afterwards. Changing
destination while the app is running on the phone disturbs that session.

**The narration templates no longer depend on the host's language.** Until 27 Sep 2026
`NarrationTemplateLocalizationTests` resolved its key with `String(localized:)`, so it failed on any
clone that came up Spanish; it now reads `LocalizedStringResource.key` and passes in either language
(D142). `UIStringLocalizationTests` is still simulator-only, for the reason below.

**The destination is not a preference — `UIStringLocalizationTests` cannot pass on a device at all.**
`UIStringLocalizationTests` reads the String Catalog through `URL(fileURLWithPath: #filePath)`,
the *build machine's* path. A simulator shares the Mac's filesystem; a device has no `/Users/…`
tree, so `declaredKeys` falls back to `[]` and the test fails its own `#require`. On 2026-09-26 a
⌘U on `iPhone de CR` returned **11 failures**; the same code on `iPhone 17 Pro (27.0)` returned
**268 passing**. Eight of the eleven were the destination. Before reading a localization failure as
a missing translation, check the built artefact:
`plutil -convert json -o - <app>/es.lproj/Localizable.strings`.

**⌘U is the fast path here.** The full suite takes **2.17 s** by hand. `RunSomeTests` has wedged
on six consecutive attempts on this machine — `.xcresult` created, then 20+ minutes with no
progress — while `BuildProject` answers in 4–9 s and `RunCodeSnippet` works normally. When a
behaviour needs proving and the runner is wedged, `RunCodeSnippet` against the real type is a
genuine oracle; that is how D128's validator exemption was verified.

**`RunSomeTests`/`RunAllTests` silently return `notRun` while the device destination is active** —
every test comes back `"state": "No result"` with no error explaining why. It is not a broken
test; it is the destination. Switch back to `iPhone 17 Pro (27.0)` and re-run (Day 23).

## Verifying things the build log does not show

**Build settings** — read the compiler's own command line, not the settings table:

```
GetBuildLog { severity: "remark", pattern: "swift-version 6" }   → every compile task
GetBuildLog { severity: "remark", pattern: "swift-version 5" }   → nothing
```

**Info.plist keys and entitlements** — read the built product. A tool returning
`{"result": true}` is not evidence the project changed; that exact false positive cost a device
crash here (D26):

```bash
plutil -p ~/Library/Developer/Xcode/DerivedData/Foodge-*/Build/Products/Debug-iphoneos/Foodge.app/Info.plist | grep -i health
codesign -d --entitlements - --xml <app path> | plutil -p -
```

**Physical device** — device interaction is simulator-only in this Xcode (D21). Use
`RunProject`, have the user tap, then `GetConsoleOutput { pattern: "PROBE" }`. Anything logged
for verification emits **state labels only**, with `privacy: .public` or it is redacted — never
a Health value, never model output.

## Closing a unit

After the gate is green:

1. Run the audit the constitution requires for that unit — `arc-audit-concurrency` after
   concurrent code, `arc-verify-ui` + `arc-audit-hig` + `arc-audit-accessibility` after UI,
   `arc-constitution-review` before the day's last commit.
   Ask each one explicitly to check **whether each test could fail** and **whether any comment
   or doc claims more than the code does**. That is where they have found the real problems.
2. Record evidence in `docs/implementation-tasks.md` — actual numbers, not "tests pass".
3. Write any non-obvious decision into `memory/` **now**, not at end of session.
4. Commit.

## Do not

- Do not run `xcodebuild`, `swift build` or `xcrun simctl`. Xcode MCP only, unless the user names
  the CLI.
- Do not hand-edit `project.pbxproj` or any `.xcstrings`.
- Do not report a unit closed on your own reading of the code. The verifier's green is the exit
  condition.
