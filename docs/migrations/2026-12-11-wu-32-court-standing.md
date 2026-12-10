> **Judgement call:** the standing counts *days with a saved verdict* — the ritual, never categories or food (D192's line), is free on every tier, and never drops. Owner, 11 Dec 2026.

>

> Status: approved 11 Dec 2026, step 0 done. Branch `feature/WU-32-court-standing`. Decisions D194–D196.

# WU-32 — Court standing: rank, milestone stamps, rank-unlocked quips

## Context

The owner wants Foodge gamified. The app already drew the line in D192: a mechanic may count the
**ritual** (verdicts requested) and never the food; scoring eating is the guilt framing D118 bans,
and anything that shapes the dish breaches D138. Shipped today: the docket streak (Foodge+ only,
silent when broken), bribe stamps, 8 tap quips.

This unit adds a progression that **never drops** — unlike the streak — and is **free for everyone**
(the retention hook, D159: D7 > 15 %). Owner decisions taken on 11 Dec 2026:

- Scope: court rank + milestone stamps + quips unlocked by rank.
- Free for all tiers. Foodge+ keeps the streak and the full case file.
- Ladder at **1 / 5 / 15 / 30 / 60 / 100** days with a saved verdict (six ranks).
- Free users see the rank **and the exact count**; D193's "names no count" is narrowed to the lock row.
- The tap deck becomes "the quips unlocked at the person's rank"; `JudgeReactionTests`' oracle is
  rewritten under a new decision, tests first.

Target: Xcode 27, Swift 6 language mode, iOS 26.0 minimum. **No schema change, no migration** —
everything is derived from saved cases, which are never deleted (`HistoryWindow` only hides on read).

## Rules (new decisions, D194–D196 in the ledger)

- **D194 Court standing.** Standing = number of distinct local days with at least one saved
  revision. Rank = highest threshold reached in 1/5/15/30/60/100. It counts verdicts requested,
  never a category, dish or Health value. It is computed over **every** stored case, not the free
  window. It never decreases and nothing is shown or said when a day is missed.
- **D195 Milestone stamp.** A day's case number is the position of its `localDayKey` among all
  verdict-day keys, ascending (`yyyy-MM-dd` sorts lexically). When that number equals a rank
  threshold, that day's verdict and its filed case carry a stamp naming the case number and the
  rank reached. Derived, so reopening the case always shows it; nothing is persisted. Amends D193:
  the lock row still names no count; the standing does.
- **D196 Quip deck.** The deck a judge plays is the quips whose `unlockRank` the person has reached,
  in declared order. A judge with no standing (onboarding, zero verdicts) plays the 8 starter lines.
  Supersedes D146's "deck = every quip".
- Standing is cosmetic: it reaches no rule, no `select`, no entitlement. Never logged (a count
  reveals usage cadence — same reason `HistoryViewModel.Stage.logLabel` omits it).

Rank titles and the new quips are **owner copy**, EN + ES, proposed in step 2 and approved before
they are written. Titles describe standing in the court, never the person's body or discipline
(D118); Spanish follows D119.

## Implementation

Steps in order; each closes on `foodge-verify` green before the next.

0. **Persist and branch.** Copy this plan to `docs/migrations/2026-12-11-wu-32-court-standing.md`,
   add the WU-32 section to `docs/implementation-tasks.md`, branch
   `feature/WU-32-court-standing` from `develop`.

1. **Domain (Foundation only), tests first via `arc-test-engineer`.**
   - `Domain/Entities/CourtRank.swift` — `enum CourtRank: Int, CaseIterable, Comparable, Sendable`
     with `threshold`.
   - `Domain/UseCases/CourtStanding.swift` — modelled on `Domain/UseCases/DocketStreak.swift`
     (caseless enum, static pure functions over `Set<String>` day keys):
     `rank(verdictDays:) -> CourtRank?`, `nextThreshold(after:) -> Int?`,
     `caseNumber(of:in:) -> Int?`, `milestone(of:in:) -> CourtRank?`.
   - `FoodgeTests/Domain/UseCases/CourtStandingTests.swift` — oracle is the D194/D195 table written
     out by hand (0 → nil, 1, 4, 5, 14, 15, 99, 100, 1000; case number of first/middle/last key;
     milestone only on the exact threshold day; unknown key → nil).

2. **Copy.** Propose 6 rank titles and the rank-unlocked quips (2 per rank above the first = 10
   new lines) in EN + ES; owner approves. Strings enter the catalogue through Xcode's String
   Catalog tools only — never hand-edit `.xcstrings`.

3. **Quip deck (D196), tests first.**
   - `Presentation/Localization/JudgeQuip.swift` — new cases appended, `var unlockRank: CourtRank?`
     (`nil` = starter), `static func deck(for: CourtRank?) -> [JudgeQuip]`.
   - `Presentation/Components/Judge/JudgeReaction.swift` — deck defaults to the starter deck
     (fail-closed); `setDeck(_:)` for the owner view. Still reaches no rule and no store.
   - `arc-test-engineer` rewrites `FoodgeTests/Presentation/Judge/JudgeReactionTests.swift` against
     the new oracle **before** the change (starter deck for a fresh judge; unlocked deck in declared
     order; wraps; never repeats back-to-back). `JudgeQuipLocalizationTests` already iterates
     `allCases`, so every new line is run through `NarrationValidator` in both languages unchanged.

4. **Presentation.**
   - `Presentation/Features/Standing/CourtStandingViewModel.swift` — `@MainActor @Observable`,
     takes `any CaseStore`; `load()` reads `allCases()`, keeps the verdict-day key set (cases with a
     `latestRevision`, same filter as `HistoryViewModel.applyWindow`), exposes `rank`, `count`,
     `nextThreshold`, `milestone(for: SavedRevision)`. Factory `makeCourtStandingViewModel()` in
     `App/AppDependencies.swift`, beside `makeFoodgePlusViewModel()`.
   - `Presentation/Components/Verdict/CourtMilestoneStamp.swift` — same shape as
     `BribeAcceptedStamp.swift` (Label, measured palette pair, `.accessibilityElement(children:
     .combine)`); its own tilt so three stamps still read as separate.
   - `Presentation/Features/History/Components/CourtStandingRow.swift` — rank title, case count and
     a native `ProgressView(value:total:)` to the next rank with an explicit accessibility value;
     at the top rank, no bar. Sits in its own `Section` above `DocketStreakRow` in
     `HistoryListView.swift`, for every tier.
   - `HistoryViewModel` — expose `standing` from the already-fetched cases (no second store read);
     `HistoryCaseRow` / `CaseHeroSection` draw the stamp on a milestone day, beside the bribe seal.
   - `VerdictView.swift` — the owner creates the standing VM, reloads it in
     `.task(id: vm.currentRevision?.id)`, and draws `CourtMilestoneStamp` under the category stamp,
     gated on a saved revision exactly like `BribeAcceptedStamp` (never over an unsaved verdict).
   - `TodayBeforeVerdictView.swift` — loads the standing and calls
     `judge.setDeck(JudgeQuip.deck(for: rank))`. Onboarding judges are untouched.
   - Previews fed from `Data/SampleData/` (add sample standings there, not inline).
   - `Localization/CourtRank+DisplayName.swift` for titles, following `FoodgeFeature+DisplayName`.

5. **Docs.** `DESIGN.md` History row and stamp inventory; ledger evidence as real numbers. Also
   reconcile the WU-30-D and WU-30-I headers still marked ⬜ after #17 and #14 merged — verify
   first, then ask before ticking.

## Out of scope

Shareable card, monthly recap, wardrobe, any Foodge+ gate, widgets, notifications, promotion
pushes, streak changes. No new control on Today or onboarding.

## Verification

- `foodge-verify`: Xcode MCP build, `GetBuildLog` at `severity: "error"` **and** `"warning"` (zero
  of each), full `RunAllTests`; record counts in the ledger.
- Previews rendered serially (parallel render agents wedge the preview host): standing row at each
  rank, stamp alone and stacked with the bribe stamp, light/dark, AX5, Spanish.
- Simulator walk in demonstration mode: fresh install → first verdict shows the rank-1 stamp;
  History shows the row on the free tier with the lock row still naming no count; reopen the case →
  stamp still there; tap the judge on Today before and after a promotion → deck grows.
- Agents, in order, each asked to *"check whether each test could actually fail, and whether any
  comment, doc or ledger entry claims more than the code does"*: `arc-test-engineer` (before steps
  1 and 3), `arc-verify-ui`, `arc-audit-hig`, `arc-audit-accessibility`,
  `arc-constitution-review`. One BLOCKER and the unit does not close.
