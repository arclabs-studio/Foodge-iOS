---
title: An announcement follows the drawn stamp, not the data
tags: [foodge, decision, accessibility, voiceover, motion]
date: 2026-12-16
ledger: WU-32, D195
---

# An announcement follows the drawn stamp, not the data

The milestone stamp fades in on the verdict after the screen appears, so VoiceOver needs a status
message for it (WCAG 4.1.3). `VerdictView` posts
`AccessibilityNotification.Announcement(String(localized: rank.milestoneLabel))`.

## What was built first, and why it was wrong

The first version posted from `.onChange(of: milestone)`, where `milestone` came straight from
`standing.milestone(for: revision)`. `arc-audit-accessibility` found two faults by reading the code:

- The standing loads before the reveal reaches the stamp, so the announcement could be spoken
  while the stamp was still invisible.
- Reopening a verdict that already had its stamp changed the value from `nil` to a rank again, so
  the announcement repeated for something that was not new.

## What it is now

`VerdictView` keeps `revealedRevision: UUID?`, set only when `vm.claimReveal()` answers `true` and
this screen plays the reveal. `announcedMilestone` is non-nil only when `phase >= .stamp` **and**
the current revision is the one this screen revealed. The `.onChange` watches that value.

So the announcement is tied to the same claim as the reveal: once per revision per launch. A cold
start that replays the reveal announces once more, like the reveal itself
([[the-reveal-is-keyed-on-the-revision-id]]).

## The second fault in the same audit

`CourtStandingRow` set an `accessibilityValue` on its `ProgressView` and combined the row with
`.accessibilityElement(children: .combine)`. Whether the value survives the merge is not something
the code controls. The row now has an `accessibilityRepresentation` made of plain `Text`: the rank
title, *Cases before the judge*, and *n of m cases* (at the top rank, the count).

## What is still unproven

VoiceOver was not run. Whether the announcement is heard, or is cut off by the focus change when
the verdict screen appears, is unknown. No test asserts the label, the value or the announcement.

## How to apply

When something appears after its screen does, key the announcement on the state that draws it,
not on the data that will eventually be drawn. Then ask what happens on a second visit.
