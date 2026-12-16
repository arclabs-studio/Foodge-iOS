---
title: WU-32 — court standing, from the gamification question to the merge
tags: [foodge, session, gamification, history, accessibility, verification]
date: 2026-12-16
ledger: WU-32, D194–D196
---

# WU-32 — court standing (11–16 Dec 2026)

**Outcome:** closed and merged — PR #18 into `develop` as `9e2c993` on 16 Dec 2026. 0 warnings,
763/763 (from 677 at step 1). `CourtRank` / `CourtStanding` in Domain; one `CourtStandingViewModel`
owned by `MainTabView`; `CourtStandingRow` at the top of History on every tier;
`CourtMilestoneStamp` inside `CaseStampsRow` on the verdict and the filed case; the judge's tap
deck grows with rank. No schema change.

Plan and its **As built** list: `docs/migrations/2026-12-11-wu-32-court-standing.md`.

## Decisions taken in the session

- D194 standing = distinct local days with a saved revision; ranks at 1 / 5 / 15 / 30 / 60 / 100;
  free on every tier (owner).
- D195 milestone stamp on the day whose case number equals a threshold; derived, nothing stored.
- D196 the deck is the quips unlocked at the person's rank; no standing means the 8 starters. The
  `JudgeReactionTests` oracle was rewritten first, with the owner's explicit approval.
- Rank titles and ten unlocked quips, EN + ES (owner, 11 Dec).
- "Approve all" (owner, 16 Dec): the accessibility copy, the Spanish of three strings the agent had
  written, the two departures from the plan, and the bribe and milestone stamps sharing a row.

The reasoning and the rejected mechanics are in [[gamification-counts-the-ritual-never-the-food]].

## Lessons

- **A claim of "never" needs the one case that breaks it.** The plan, a test doc comment and the
  ledger all said the standing "never goes down". Erasing local data in Settings resets it.
  `arc-constitution-review` found it; every copy now says "a missed day never lowers it".
- **A preview fixture can make a feature unpreviewable.** `PreviewCaseStore` filed its case under
  `2026-9-18` while the revision reports `2026-09-18`, so no preview could ever match a milestone.
  The "First case" preview rendered with no stamp and looked like a view bug.
- **A count of revisions passed every test that should have caught it.** Each fixture day had
  exactly one revision. The reviewer asked for a day with two; that test is the only one that
  separates days from revisions.
- **An accessibility announcement keyed to data fires at the wrong time.** See
  [[an-announcement-follows-the-drawn-stamp-not-the-data]].
- **A Dynamic Type cap is not a layout fix.** Capping the stamp at AX3 stopped the Spanish
  mid-word break and failed WCAG 1.4.4. The fix was to restack: rosette above the text.
- **"Approve all" does not answer an either/or.** Two of the five items offered two options. The
  agent's reading was recorded as its own in the ledger, not as the owner's choice.
- **Device sessions failed again**, and the owner's recorded hand walk closed the gap — see the
  16 Dec update in [[device-interaction-synthesize-session-not-found]].

## Closed without verifying

- VoiceOver was never run: the stamp's label, the standing row's reading and the announcement's
  timing are read from code, and no test asserts them.
- The hand walk was on `410fa3d`, before `CaseStampsRow` and the accessibility changes; those were
  rendered in previews only.
- Not seen anywhere: a bribe and a milestone together on `VerdictView`, a promotion past the first
  rank, the free tier's locked row beside the standing row.
- iOS 26.

## Owed after this unit

- WU-33 (stub in the ledger): Spanish AX5 mid-word breaks in `BribeAcceptedStamp`,
  `CourtBenefactorSeal` and the category stamp.
- WU-30-D and WU-30-I are still ⬜ in the ledger although their PRs merged: D owes the owner's copy
  review and hand walk; I has two open boxes.
- The recording showed a card reading *Foodge couldn't finish reading today's evidence* on a fresh
  install without Health. Not investigated; it is outside this unit.
