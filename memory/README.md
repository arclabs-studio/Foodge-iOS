---
title: Foodge memory
tags: [foodge, memory, index]
updated: 2026-12-16
---

# Foodge memory

Working memory for the Foodge build. The point is that the *next* agent — or the next me,
after a compaction — can reconstruct not just what the code does but **why it is that way and
what already went wrong**.

## What goes where

| Folder | Holds | Write one when |
|---|---|---|
| `decisions/` | Why a fork was taken, and what the alternative cost | You chose between two defensible options, or deviated from the plan |
| `troubleshooting/` | A concrete failure and its root cause | Something broke in a way that cost real time and could recur |
| `sessions/` | What a working session actually did | At the end of any session that produced commits |

**Write the note when the decision is made, not at the end of the session.** You are already
writing the ledger's D-number at that moment; the note costs nothing extra then, and it is the
only version that survives an unexpected compaction. Code survives a lost session. The *why*
does not.

Numbered decisions (D1, D2, …) live in `docs/implementation-tasks.md` — that is the canonical
ledger and the audit trail. This folder is for the ones that carry a *lesson*, written long
enough to be useful cold. A note here links back to its ledger number.

## Conventions

- One idea per file, kebab-case filename, `.md`.
- Frontmatter: `title`, `tags`, `date`, and `ledger` when a numbered decision exists.
- Link with `[[wikilinks]]` so the vault renders the graph.
- Write for someone with no memory of the session. Name the file, the symbol, the error text.
- Never record a Health value, a user note or a model prompt. Behaviour and state labels only.

## Index

### Decisions
- [[swift-6-language-mode-not-template-default]] — the template ships Swift 5 and hides it
- [[device-interaction-is-simulator-only]] — how device verification actually works here
- [[file-protection-complete-unless-open]] — why not `.complete` on a live database
- [[metric-preference-and-failure-reporting]] — energy vs steps, and which refusal is reported
- [[baseline-window-ownership]] — who owns calendar correctness
- [[claude-md-kept-out-of-the-remote]] — why hiding one file was the wrong fix
- [[audit-prompts-should-target-evidence]] — ask whether a test *could fail*
- [[exclusions-screen-waits-for-the-catalogue]] — a picker over identifiers that do not exist yet
- [[schema-v1-grows-tracking-representative]] — the standing question, not the per-day one
- [[colour-sets-before-artwork]] — why an `.xcassets` write is not a pbxproj edit
- [[protocol-seams-for-the-onboarding-viewmodel]] — and why a `#Preview` is a composition root
- [[a-sixth-health-state-for-a-failed-request]] — a failed request is not an absence
- [[the-catalogue-is-a-domain-constant-not-a-seam]] — 27 compile-time values need no protocol
- [[dynamic-name-keys-need-a-shipped-strings-oracle]] — seed-and-delete, and a locale API that lies in tests
- [[rotation-is-a-continuous-day-index]] — never day-of-year, never the candidate count
- [[calorie-references-stand-alone-until-a-meal-picks-one]] — verified references, wired to nothing yet
- [[recorded-intake-is-an-enum-not-two-fields]] — "replaces, never adds" as a type-level guarantee
- [[case-store-schema-v1-shape]] — blob evidence, two-case appeals, one day-key source
- [[today-viewmodel-bypasses-verdict-engine]] — a protocol that fits no caller stays unconformed
- [[tracking-confirmation-must-discard-not-replay]] — "No" must not replay into the same guard
- [[no-match-still-reaches-a-verdict]] — the category rules even when the dish pick can't
- [[history-load-must-never-guard-on-stage]] — a stage guard that's correct on Today and wrong on History
- [[reminder-toggle-tracks-the-system-not-the-switch]] — `onChange` echoes the app's own revert
- [[deletion-is-its-own-seam-and-the-latch-must-be-cleared]] — wiping data, and the latch that survives it
- [[demo-preferences-must-be-seeded-from-the-scenario]] — the snapshot's constraints are never read by dish selection
- [[swapping-the-container-needs-an-id-not-just-modelcontainer]] — `.modelContainer` alone leaves the live view models alive
- [[demo-evidence-must-merge-the-callers-context]] — a verbatim snapshot silently deletes the "add context" step
- [[a-loading-state-tears-down-everything-below-it]] — a failure path routed through `.loading` is invisible to everyone
- [[a-wedged-runner-decides-which-pass-ships]] — an unclosable verification loop is a scope constraint
- [[a-disabled-continue-and-a-hidden-skip-flip-together]] — every exit from a screen disabled at once
- [[an-auditors-fix-stops-at-its-own-diff]] — a diff-scoped audit cannot close an app-wide floor
- [[a-preview-named-after-a-state-it-never-showed]] — a self-resetting view cannot be driven from outside
- [[contrast-is-measured-per-surface-not-per-colour]] — a footer is not a row; 4.73:1 there was 4.23:1 here
- [[a-tappable-character-must-not-move-under-the-finger]] — a bubble above the judge moved the judge
- [[a-standalone-preview-hides-scrollview-layout]] — host card previews in a ScrollView
- [[the-reveal-is-keyed-on-the-revision-id]] — not a flag, not the value; once per launch
- [[forms-keep-the-system-background]] — D148, the user's call; a preference recorded as a necessity first
- [[an-icon-colour-says-whether-it-acts]] — D150/D151, HIG-checked before building; the iOS gauge has no marker
- [[recency-was-never-wired]] — a tested use case is not a wired feature
- [[pescatarian-removed-and-maps-to-omnivore]] — the one deliberate diet relaxation
- [[entitlement-is-derived-never-persisted]] — no isPlus flag; StoreKit is the source of truth
- [[free-history-hides-never-deletes]] — the 7-day limit is a read-time filter
- [[docket-streak-counts-the-ritual-not-food]] — D192/D193: a streak counts verdicts requested; the free window is today + 6
- [[product-text-follows-the-storefront]] — D191: StoreKit names follow the storefront, not the device language
- [[widget-reads-a-snapshot-not-the-store]] — the store stays put; the widget gets a figure-free file
- [[gamification-counts-the-ritual-never-the-food]] — D194–D196: court standing, and the mechanics that stay rejected
- [[an-announcement-follows-the-drawn-stamp-not-the-data]] — key a VoiceOver announcement on the state that draws, then ask about the second visit
- [[a-pack-dish-has-its-own-rotation-slot]] — D197–D199: packs append, base slots never move, free by default

### Troubleshooting
- [[healthkit-terminates-without-usage-description]] — a tool said success and changed nothing
- [[filter-branch-deletes-the-working-file]] — purging a tracked file takes the file with it
- [[string-catalog-edit-marks-translations-machine-made]] — the state is the tool's choice, not ours
- [[sf-symbol-checkmark-hijacks-voiceover-selection]] — a symbol *name* the OS itself recognizes, no modifier stops it
- [[a-form-row-truncates-what-a-stage-wraps]] — the same stamp hyphenated on a stage and truncated in a Form row
- [[swiftdata-unique-does-not-throw-on-save]] — `@Attribute(.unique)` merges silently, it never throws
- [[localization-tests-cannot-pass-on-a-physical-device]] — `#filePath` is the build machine's path
- [[the-wedged-runner-was-a-stale-test-operation]] — probe with one test; the refusal arrives in seconds
- [[a-navigation-link-in-a-form-is-a-row]] — the inline Continue was white on a clear row, with a chevron
- [[device-interaction-synthesize-session-not-found]] — the session dies after it starts; two attempts, then a recorded hand walk

### Sessions
- [[2026-09-18-day-18-and-19]] — project creation through the persistence layer
- [[2026-09-19-wu-19-d-onboarding]] — the day Foodge got a user interface, and what four auditors caught
- [[2026-09-21-wu-21-b-today-flow]] — the day the verdict became a screen, and two bugs no test caught
- [[2026-11-30-wu-30-0-recency-wiring]]
- [[2026-12-01-wu-30-a-storekit-foundation]] — StoreKit 2 entitlements with no UI
- [[2026-12-16-wu-32-court-standing]] — court standing from question to merge, and what closed unverified
- [[2026-12-19-wu-30-f-plant-based-pack]] — the pack built and gated; renders owed on a broken preview runtime
