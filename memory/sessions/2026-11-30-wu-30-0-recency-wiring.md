---
title: WU-30-0 — recency wired, and the monetization questions settled
tags: [foodge, session, today, selection, monetization]
date: 2026-11-30
---

# WU-30-0 — recency wired (D160, D164), then Q1–Q7

## WU-30-0

"Avoid the last three days" (D139) had never reached the app: `TodayViewModel.finish` built its
`DishSelectionRequest` without `recentSelections`. Fixed through a `CaseStore` protocol extension
`recentSelections()` over `allCases()` — one entry per saved day, the latest revision's pick,
dated by `evidence.evaluatedAt` (D164). Merged as PR #11 (`936087f`). 435/435 tests, 0 warnings.

## What the auditor caught

`arc-constitution-review` found the first draft caught `CancellationError` in the generic
"history unreadable" branch, so a cancelled request would still have produced and saved a
verdict. A cancelled read now returns to `.gathering` and records nothing, pinned by
`aCancelledHistoryReadRecordsNothing`. It also found that no test pinned `evaluatedAt` over
`createdAt`. The two are equal in production (`PersistenceActor` sets one from the other), so a
fixture now sets them 30 days apart.

**A degrade path that catches everything also catches cancellation.** Check for it every time a
`catch` turns a failure into a fallback.

## Mutation checks

Each new test was shown to fail against a mutant before being trusted. There were three mutants:
passing `[]`, removing the cancellation catch, and dating by `createdAt`. One mutant built via
`sed` matched three call sites and broke the build. Use a single-occurrence edit for mutants.

## Then: monetization questions

Q1–Q5 and Q7 were decided as recommended (D165–D170). The alternative judge left launch. See
`memory/decisions/monetization-open-questions-settled.md`. D163 still waits on the tester's
screenshot.
