> **Judgement call:** a streak counts *verdicts requested on consecutive local days* — the ritual, never categories or food (owner, 9 Dec 2026). It amends DESIGN.md's "no counts, no streaks" (D192). Free history **hides, never deletes** (D155): every case stays in the store.
>
> Status: planned 9 Dec 2026, not started. Branch `feature/WU-30-D-case-file`. Execute in a fresh session from this file.

# WU-30-D — The case file

## Context

Foodge+ sells "the full case file" ("Every past verdict, plus streaks." on the sheet), but History shows
every case to everyone today. D180 blocks any TestFlight or App Review build until D, E and F land, so
this unit is on the release path. D155 says the free 7-day history **hides and never deletes**. D168 says
a refund locks and a repurchase shows everything again. D161 says entitlement is derived and never stored.

Owner answers (9 Dec 2026):
- **A streak is a docket streak:** consecutive local days with a saved verdict. It counts the ritual,
  not food. Owners only. It amends the "no counts, no streaks" line in DESIGN.md.
- **The locked row shows only when older cases are actually hidden.** It shows no count, and tapping it
  opens the Foodge+ sheet (the D176 entry point).
- **The window is today plus the 6 days before it**, in the device calendar's time zone.

## Approach

### Domain (pure, Foundation only)
1. **`Domain/UseCases/HistoryWindow.swift`**:
   `enum HistoryWindow { static let freeDays = 7; static func apply(_ cases: [SavedCase], ownsCaseFile: Bool, today: Date, calendar: Calendar) -> HistoryWindow.Result }`.
   - `Result { visible: [SavedCase]; hasHiddenCases: Bool }`.
   - An owner sees every case, and `hasHiddenCases` is false.
   - Free tier: compute `cutoff = LocalDayKey.key(for: calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: today)), in: calendar.timeZone)`.
     Keep a case when its key is a valid zero-padded `yyyy-MM-dd` and `>= cutoff`.
   - Order is preserved. Nothing is mutated.
   - An unreadable key is hidden on the free tier and shown to an owner. It can't be proved to fall
     inside 7 days, and owners still see it, so this is no data loss.
   - Day math goes through the calendar and never `86_400 * n`. That is what makes it DST-safe.
2. **`Domain/UseCases/DocketStreak.swift`**: `static func current(dayKeys: Set<String>, today: Date, calendar: Calendar) -> Int`.
   - Counts consecutive local days that have a case, ending today.
   - If today has no case yet, the count ends yesterday, so the streak doesn't "break" before tonight's
     verdict.
   - Steps go through `calendar.date(byAdding: .day, value: -1, …)` and `LocalDayKey`.
   - Known limit, same as D188: case keys use the evidence's time zone, so travel can shift a day.

### Presentation
3. **`HistoryViewModel`**:
   - Gains `clock: any EvaluationClock`, injected through `AppDependencies.makeHistoryViewModel()`,
     which already holds `clock`.
   - Keeps the full fetched array privately.
   - New observable state: `months`, `showsCaseFileRow: Bool` and `streak: Int?`. The streak is set
     only for an owner and only when it is at least 2. When there is no streak, no message is shown.
   - `func setCaseFileOwned(_ owned: Bool)` re-applies the window with **no re-fetch**.
   - `load()` applies the window after fetching.
   - `Stage.loaded` still carries all cases, so the "No cases yet" check is based on the store, not the
     window. A free user whose cases are all old sees only the locked row.
4. **`HistoryFlowView`**:
   - Adds `.onChange(of: foodgePlus.ownsPlus, initial: true) { vm.setCaseFileOwned($1) }`. This is a
     relay only; the logic stays in the view model and Domain.
   - Owns `@State isShowingFoodgePlus` and `.sheet { FoodgePlusSheet(vm: foodgePlus) }`. The sheet
     already carries the purchase-failure alert.
   - Demonstration mode needs no new code. `DemonstrationEntitlements` owns everything (D169), so it
     shows all cases and the streak, and never the row.
5. **New components**, one type per file, each with previews fed from sample data:
   - `History/Components/CaseFileLockedRow.swift`: a `Button` in its own last `Section`, using the
     `FoodgeFeature.caseFile` symbol.
     - Title: *The case file* / *El expediente completo*.
     - Detail: *Older verdicts are kept. Foodge+ shows them all.* / *Los veredictos anteriores se
       guardan. Foodge+ los muestra todos.*
     - Accessibility hint: *Opens Foodge+*.
   - `History/Components/DocketStreakRow.swift`: a non-interactive first `Section`.
     - Copy: *%lld days in a row before the judge* / *%lld días seguidos ante el juez*, plural-varied.
     - Use `.accessibilityElement(children: .combine)`.
   - All copy is final only after the owner reviews it, and goes in through `StringCatalogEdit` (never
     a hand edit). It must not break the voice rules (D118, D119): never "keep it up" and no guilt.
6. **`HistoryListView`**:
   - Renders the streak section first, then the months, then the locked row.
   - Replace the "No totals and no streaks" comment with the new decision.
7. **Sample data**: extend `PreviewDependencies.historyPopulated` to more than 7 consecutive days, so
   both the free preview (locked row) and the owned preview (all days plus streak) show something.

### Ledger and docs
- **D192**, the docket streak:
  - Owners only, shown when at least 2, ending today or yesterday.
  - Amends DESIGN.md's History row and the 2026-10-13 form-screens note.
  - Reason: it counts verdicts requested, never categories or food.
- **D193**, the window:
  - Today plus 6 days in the device time zone.
  - The locked row shows only when something is hidden, with no count.
  - Unreadable keys are hidden on the free tier only.
- Write memory notes at decision time: `memory/decisions/docket-streak-counts-the-ritual-not-food.md`.
  Update `free-history-hides-never-deletes.md` with the window definition.
- `foodge-verify` suite list: add the new suites.
- WU-30-D evidence goes in as real numbers.

## Critical files
- New: `Foodge/Foodge/Domain/UseCases/HistoryWindow.swift`, `DocketStreak.swift`,
  `Presentation/Features/History/Components/CaseFileLockedRow.swift`, `DocketStreakRow.swift`.
- Changed: `Presentation/Features/History/HistoryViewModel.swift`, `HistoryFlowView.swift`,
  `HistoryListView.swift`, `App/AppDependencies.swift`, `Data/SampleData/PreviewDependencies.swift`,
  `Resources/Localizable.xcstrings` (through MCP only), `DESIGN.md`, `docs/implementation-tasks.md`.
- Reuse:
  - `LocalDayKey.key(for:in:)` (`Domain/Entities/LocalDayKey.swift`).
  - `EvaluationClock` / `FixedClock`.
  - `HistoryMonth.grouping`, which runs on the visible cases.
  - `FoodgePlusSheet`, `FoodgePlusViewModel.ownsPlus`.
  - `FoodgeFeature+Symbol`.
  - `TestCalendar.madrid`.
  - The in-memory `PersistenceActor` pattern from `CaseStoreTests`.

## Tests (arc-test-engineer first, failing before code)
- **`HistoryWindowTests`**:
  - The today−6 boundary is in and today−7 is out.
  - The DST week: Madrid spring-forward, 29 Mar 2026. It must fail against `startOfDay - 6*86400`.
  - An owner sees all.
  - `hasHiddenCases` is false when nothing is old.
  - An unreadable key is hidden for free and shown for an owner.
  - Order is preserved.
- **`DocketStreakTests`**:
  - Consecutive days.
  - A gap.
  - Today missing counts from yesterday.
  - Today and yesterday both missing gives 0.
  - Across the DST night.
  - Empty gives 0.
- **`HistoryViewModelTests`** additions:
  - Free shows 7 days and the row.
  - `setCaseFileOwned(true)` shows all with no second fetch (asserted through the fixture's call count).
  - Owned with a streak of 1 gives `nil`.
  - Free gives a `nil` streak.
- **`HistoryCaseFileStoreTests`** (integration, real in-memory `PersistenceActor`):
  - Record 10 days.
  - `allCases().count == 10` before gating, after a free load, after owned, and after free again.
  - Visible counts are 7, then 10, then 7. This is the ledger's "nothing is ever deleted" check, which a
    test on the pure function alone cannot fail.
- **Mutation checks**, each reverted and recorded:
  - Use 86 400 s math.
  - Use `>` instead of `>=` at the cutoff.
  - Skip the re-apply in `setCaseFileOwned`.
  - Drop the today-missing rule in the streak.

## Verification
1. `foodge-verify`: `BuildProject` (for testing), then `GetBuildLog severity:"warning"` → 0, then
   `RunSomeTests` on every suite with real counts.
2. `RenderPreview`: History free (locked row), owned (streak plus all days), empty, all-old free (row
   only); `es`; AX5; dark. Use iOS 27, plus iOS 26 if a runtime is installed.
3. Audits, each told to *check whether each test could actually fail and whether any comment, doc or
   ledger entry claims more than the code does*:
   - `arc-verify-ui` (loop until ✅).
   - `arc-audit-hig`.
   - `arc-audit-accessibility`.
   - `arc-constitution-review`.
   - `arc-audit-concurrency` only if new async code appears beyond `load()`.
4. Owner hand walk in the simulator:
   - Free sees the window, then tap the row to get the sheet.
   - Buy Foodge+ and all days show, with no relaunch.
   - Refund in Transaction Manager, relaunch (D190), and 7 days show again with the same case count.
   - The demo shows all days with no row.
   - The older-than-7 path depends on the cases already in the simulator store. If there are none,
     that path is covered by previews and the integration test, and the walk says so.
5. Branch `feature/WU-30-D-case-file` off `develop`. Then commit, push, and open a PR to `develop`.
