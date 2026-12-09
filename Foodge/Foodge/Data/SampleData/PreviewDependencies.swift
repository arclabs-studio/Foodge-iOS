//
//  PreviewDependencies.swift
//  Foodge
//
//  Created by ARC Labs Studio on 19/09/2026.
//

#if DEBUG
    import Foundation

    /// The dependency sets previews are built from.
    ///
    /// A `#Preview` is a composition root, which is why this file may name ``AppDependencies``
    /// while production Presentation code may not (D34). It is `#if DEBUG` and never reaches the
    /// shipped binary — so every `#Preview` that names it sits inside `#if DEBUG` too: a Release
    /// build still compiles `#Preview` bodies, and an unguarded one fails the archive.
    ///
    /// It vends **Domain-typed seams only**, never a ready-made ViewModel: handing out a ViewModel
    /// would put presentation decisions in Data and quietly become a second place where a screen's
    /// state is decided.
    enum PreviewDependencies {
        /// A device with Health, a typical recorded fortnight, and a store that accepts writes.
        static var all: AppDependencies {
            connected(SyntheticScenarios.modestAllowance)
        }

        /// A device with no Health data at all.
        static func healthUnavailable() -> AppDependencies {
            make(
                authorization: PreviewAuthorization(isHealthDataAvailable: false),
                snapshot: SyntheticScenarios.noHealthData.snapshot
            )
        }

        /// Health connected, reading one labelled demonstration scenario.
        static func connected(_ scenario: SyntheticScenario) -> AppDependencies {
            make(
                authorization: PreviewAuthorization(isHealthDataAvailable: true),
                snapshot: scenario.snapshot
            )
        }

        /// Everything readable, but the store refuses to write — the save-failed state.
        static func savingFails() -> AppDependencies {
            make(
                authorization: PreviewAuthorization(isHealthDataAvailable: true),
                snapshot: SyntheticScenarios.modestAllowance.snapshot,
                storeFailure: .saveFailed
            )
        }

        /// A day already ruled on: reopening returns the saved revision without regenerating it.
        static func reopeningSavedCase(
            _ scenario: SyntheticScenario = SyntheticScenarios.modestAllowance,
            preferencesDraft: PreferencesDraft? = nil,
            decision: VerdictDecision
        ) -> AppDependencies {
            let evidence = scenario.snapshot
            let dependencies = make(
                authorization: PreviewAuthorization(isHealthDataAvailable: true),
                snapshot: evidence,
                seededPreferences: preferencesDraft
            )
            let seeded = SavedRevision(
                id: UUID(),
                sequence: 0,
                createdAt: evidence.evaluatedAt,
                decision: decision,
                evidence: evidence,
                catalogueVersion: DishCatalogue.version,
                dishOutcome: PersistedDishOutcome(
                    variantID: "dish.pasta.pesto",
                    family: .pasta,
                    alternativeVariantID: nil,
                    alternativeFamily: nil
                ),
                narrationText: nil
            )
            return AppDependencies(
                authorization: dependencies.authorization,
                evidence: dependencies.evidence,
                store: dependencies.store,
                caseStore: PreviewCaseStore(seeded: seeded, matching: evidence),
                clock: dependencies.clock,
                narrator: dependencies.narrator,
                reminders: dependencies.reminders,
                localData: dependencies.localData,
                entitlements: dependencies.entitlements
            )
        }

        /// Nine consecutive days of History ending on the evaluation day — a balanced day, a treat
        /// day, a light day and balanced days behind them — plus one a month earlier. Enough for
        /// every `CaseDetailView` outcome, for the free window to hide something, and for an owner's
        /// docket streak (D192, D193). The no-match day and the appealed day left with D138/D139:
        /// neither outcome exists.
        static var historyPopulated: AppDependencies {
            history(HistorySeedCases.all)
        }

        /// History whose only case is a month old: on the free tier only the locked row shows.
        static var historyOlderThanTheWindow: AppDependencies {
            history(HistorySeedCases.olderThanTheWindow)
        }

        private static func history(_ cases: [SavedCase]) -> AppDependencies {
            let base = make(
                authorization: PreviewAuthorization(isHealthDataAvailable: true),
                snapshot: SyntheticScenarios.modestAllowance.snapshot
            )
            return AppDependencies(
                authorization: base.authorization,
                evidence: base.evidence,
                store: base.store,
                caseStore: PreviewHistoryCaseStore(cases: cases),
                clock: base.clock,
                narrator: base.narrator,
                reminders: base.reminders,
                localData: base.localData,
                entitlements: base.entitlements
            )
        }

        /// Settings with a notification centre that refuses permission — the one reminder state
        /// that cannot be reached in a preview any other way.
        static func reminderRefused() -> AppDependencies {
            make(
                authorization: PreviewAuthorization(isHealthDataAvailable: true),
                snapshot: SyntheticScenarios.modestAllowance.snapshot,
                reminderFailure: .reminderNotAuthorized
            )
        }

        /// Settings and the Foodge+ sheet in one purchase state: not owned, owned, a Restore that
        /// fails, or a demonstration, which offers no purchase at all (D177). `bribes` are the ones
        /// still standing, for the jar's reaction, the stamp and the seal (D165).
        static func foodgePlus(
            owned: Bool = false,
            restoreFailure: FoodgeError? = nil,
            offersPurchases: Bool = true,
            bribes: [BribeRecord] = []
        ) -> AppDependencies {
            let base = all
            return AppDependencies(
                authorization: base.authorization,
                evidence: base.evidence,
                store: base.store,
                caseStore: base.caseStore,
                clock: base.clock,
                narrator: base.narrator,
                reminders: base.reminders,
                localData: base.localData,
                entitlements: PreviewEntitlements(
                    owned: owned,
                    restoreFailure: restoreFailure,
                    offersPurchases: offersPurchases,
                    bribes: bribes
                )
            )
        }

        private static func make(
            authorization: PreviewAuthorization,
            snapshot: EvidenceSnapshot,
            storeFailure: FoodgeError? = nil,
            seededPreferences: PreferencesDraft? = nil,
            reminderFailure: FoodgeError? = nil
        ) -> AppDependencies {
            AppDependencies(
                authorization: authorization,
                evidence: PreviewEvidence(scripted: snapshot),
                store: PreviewStore(failure: storeFailure, seeded: seededPreferences),
                caseStore: PreviewCaseStore(failure: storeFailure),
                clock: SyntheticScenarios.clock,
                narrator: PreviewNarrator(),
                reminders: PreviewReminders(failure: reminderFailure),
                localData: PreviewLocalData(failure: storeFailure),
                entitlements: PreviewEntitlements()
            )
        }
    }

    extension DemonstrationControls {
        /// Controls that render every state truthfully and do nothing when tapped.
        ///
        /// A preview has no session to switch, so starting or leaving a demonstration from one
        /// would be a lie either way; inert is the honest answer and keeps each `#Preview` a
        /// single line.
        static var previewInert: Self {
            DemonstrationControls(running: nil, failure: nil, start: { _ in }, exit: {})
        }

        /// The same, with a demonstration reported as running — for the Settings variants where
        /// two rows are hidden and the sixth reads "Exit demonstration".
        static var previewRunning: Self {
            DemonstrationControls(running: .modestAllowance, failure: nil, start: { _ in }, exit: {})
        }

        /// The same, reporting a failed attempt to start — for the failure row
        /// `DemonstrationScenariosView` shows below the list (no preview covered it before).
        static var previewFailed: Self {
            DemonstrationControls(running: nil, failure: .storeUnavailable, start: { _ in }, exit: {})
        }
    }

    /// Reports availability without presenting anything — there is no system sheet in a preview.
    private struct PreviewAuthorization: HealthAuthorizing {
        let isHealthDataAvailable: Bool

        /// `shouldRequest`, so the "Connect" previews walk the first-run path. The
        /// already-answered state has its own preview in `HealthUnavailableSection`, built from
        /// the state directly rather than by reaching this far.
        func readRequestStatus() async -> HealthRequestStatus {
            .shouldRequest
        }

        func requestReadAuthorization() async throws {
            guard isHealthDataAvailable else {
                throw FoodgeError.healthUnavailable
            }
        }
    }

    /// Answers with one fixed, in-voice flourish so previews show the narrated state without a
    /// model — previews run on a simulator, which has no Apple Intelligence at all. Returning
    /// `nil` here instead would show the reviewed template, which every template preview already
    /// covers.
    private struct PreviewNarrator: VerdictNarrator {
        func flourish(for _: VerdictDecision, dishName _: String) async -> String? {
            "The defence pleaded tiredness; the court finds pasta a proportionate remedy."
        }
    }

    /// Accepts or refuses the reminder, and forgets it when the preview ends. Nothing here
    /// reaches `UNUserNotificationCenter` — a preview must never raise a permission prompt.
    private struct PreviewReminders: ReminderService {
        let failure: FoodgeError?

        func schedule(at _: DateComponents) async throws {
            if let failure {
                throw failure
            }
        }

        func cancel() async {}
    }

    /// A fixed purchase state that never changes. Previews never reach StoreKit: Restore either
    /// succeeds with nothing new or throws the scripted failure. The free tier by default.
    private struct PreviewEntitlements: EntitlementProviding {
        var owned = false
        var restoreFailure: FoodgeError?
        var offersPurchases = true
        var bribes: [BribeRecord] = []

        func current() async -> Entitlements {
            Entitlements(features: owned ? Set(FoodgeFeature.allCases) : [], bribes: bribes)
        }

        func updates() async -> AsyncStream<Entitlements> {
            AsyncStream { $0.finish() }
        }

        func restore() async throws {
            if let restoreFailure {
                throw restoreFailure
            }
        }

        func processUnfinished() async {}
    }

    /// Reports deletion as done, or refuses it, without a store to empty.
    private struct PreviewLocalData: LocalDataErasing {
        let failure: FoodgeError?

        func eraseLocalData() async throws {
            if let failure {
                throw failure
            }
        }
    }

    /// Hands back one fixed snapshot, whatever it is asked for.
    private struct PreviewEvidence: HealthEvidenceProvider {
        let scripted: EvidenceSnapshot

        func snapshot(
            at _: Date,
            calendar _: Calendar,
            context _: DailyContext,
            constraints _: DietaryConstraints
        ) async throws -> EvidenceSnapshot {
            scripted
        }
    }

    /// Accepts writes and keeps them for the life of the preview, or refuses them all.
    private actor PreviewStore: PreferencesStore {
        private let failure: FoodgeError?
        private var drafts: [PreferencesDraft]

        init(failure: FoodgeError?, seeded: PreferencesDraft? = nil) {
            self.failure = failure
            drafts = seeded.map { [$0] } ?? []
        }

        func savePreferences(_ draft: PreferencesDraft) async throws {
            if let failure {
                throw failure
            }
            drafts.append(draft)
        }

        func preferences() async throws -> PreferencesDraft? {
            drafts.last
        }
    }

    /// Reopens a seeded case for its own local day, records writes for the life of the preview,
    /// or refuses them all — mirroring `PreviewStore`'s shape for `CaseStore`.
    private actor PreviewCaseStore: CaseStore {
        private let failure: FoodgeError?
        private var seeded: SavedCase?

        init(failure: FoodgeError? = nil) {
            self.failure = failure
            seeded = nil
        }

        init(seeded revision: SavedRevision, matching evidence: EvidenceSnapshot) {
            failure = nil
            seeded = SavedCase(localDayKey: Self.localDayKey(for: evidence), revisions: [revision])
        }

        func savedCase(matching evidence: EvidenceSnapshot) async throws -> SavedCase? {
            guard let seeded, seeded.localDayKey == Self.localDayKey(for: evidence) else { return nil }
            return seeded
        }

        @discardableResult
        func recordRevision(_ draft: NewRevisionDraft) async throws -> SavedRevision {
            if let failure {
                throw failure
            }
            let priorRevisions = seeded?.revisions ?? []
            let revision = SavedRevision(
                id: UUID(),
                sequence: priorRevisions.count,
                createdAt: draft.evidence.evaluatedAt,
                decision: draft.decision,
                evidence: draft.evidence,
                catalogueVersion: draft.catalogueVersion,
                dishOutcome: draft.dishOutcome,
                narrationText: nil
            )
            seeded = SavedCase(
                localDayKey: Self.localDayKey(for: draft.evidence),
                revisions: priorRevisions + [revision]
            )
            return revision
        }

        @discardableResult
        func attachNarration(_ text: String, to revisionID: UUID) async throws -> SavedRevision {
            guard
                let seeded,
                let existing = seeded.revisions.first(where: { $0.id == revisionID })
            else {
                throw FoodgeError.revisionNotFound
            }
            guard existing.narrationText == nil else { return existing }

            let updated = existing.attachingNarration(text)
            self.seeded = SavedCase(
                localDayKey: seeded.localDayKey,
                revisions: seeded.revisions.map { $0.id == revisionID ? updated : $0 }
            )
            return updated
        }

        func allCases() async throws -> [SavedCase] {
            guard let seeded else { return [] }
            return [seeded]
        }

        private static func localDayKey(for evidence: EvidenceSnapshot) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: evidence.timeZoneIdentifier) ?? .gmt
            let components = calendar.dateComponents([.year, .month, .day], from: evidence.evaluatedAt)
            return "\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
        }
    }

    /// A fixed set of saved cases for `PreviewDependencies.historyPopulated`, read-only for the
    /// life of the preview — History never writes.
    private actor PreviewHistoryCaseStore: CaseStore {
        private let cases: [SavedCase]

        init(cases: [SavedCase]) {
            self.cases = cases
        }

        func savedCase(matching evidence: EvidenceSnapshot) async throws -> SavedCase? {
            cases.first { $0.localDayKey == Self.localDayKey(for: evidence) }
        }

        @discardableResult
        func recordRevision(_ draft: NewRevisionDraft) async throws -> SavedRevision {
            // Unreachable from the History screens this store backs — they only ever read.
            SavedRevision(
                id: UUID(),
                sequence: 0,
                createdAt: draft.evidence.evaluatedAt,
                decision: draft.decision,
                evidence: draft.evidence,
                catalogueVersion: draft.catalogueVersion,
                dishOutcome: draft.dishOutcome,
                narrationText: nil
            )
        }

        @discardableResult
        func attachNarration(_: String, to _: UUID) async throws -> SavedRevision {
            // Unreachable from the History screens this store backs — they only ever read, and
            // narration runs on Today. Reported honestly rather than inventing a revision.
            throw FoodgeError.revisionNotFound
        }

        func allCases() async throws -> [SavedCase] {
            cases.sorted { $0.localDayKey > $1.localDayKey }
        }

        /// The real store's key, zero-padded, so the free window reads these cases as it would
        /// saved ones (D193).
        private static func localDayKey(for evidence: EvidenceSnapshot) -> String {
            evidence.localDayKey
        }
    }

    /// The days ``PreviewDependencies/historyPopulated`` seeds, each shifted back from
    /// `SyntheticScenarios.evaluationDate` so every case gets its own local day.
    private enum HistorySeedCases {
        /// Shifts `date` back by `days`, falling back to the unshifted date on the
        /// documented-unreachable failure path — same idiom `SyntheticScenarios.date` uses.
        static func shifted(_ date: Date, byDays days: Int) -> Date {
            SyntheticScenarios.calendar.date(byAdding: .day, value: -days, to: date) ?? date
        }

        static func evidence(_ scenario: SyntheticScenario, shiftedByDays days: Int) -> EvidenceSnapshot {
            let original = scenario.snapshot
            return EvidenceSnapshot(
                evaluatedAt: shifted(original.evaluatedAt, byDays: days),
                timeZoneIdentifier: original.timeZoneIdentifier,
                today: original.today,
                availability: original.availability,
                context: original.context,
                constraints: original.constraints,
                intake: original.intake,
                body: original.body,
                isSynthetic: original.isSynthetic
            )
        }

        /// A decision built from an allowance whose figures are stated here rather than recomputed,
        /// so a History preview shows the same arithmetic the evidence screen renders.
        static func decision(
            category: DinnerCategory,
            share: Double,
            maintenanceKilocalories: Double = 2000,
            reasonCode: ReasonCode,
            evidence: EvidenceSnapshot
        ) -> VerdictDecision {
            let allowanceKilocalories = maintenanceKilocalories * share
            return VerdictDecision(
                category: category,
                basis: .energyBalance(
                    EnergyAllowance(
                        activeKilocalories: 400,
                        restingKilocalories: maintenanceKilocalories - 400,
                        intakeKilocalories: maintenanceKilocalories - allowanceKilocalories,
                        maintenanceKilocalories: maintenanceKilocalories,
                        allowanceKilocalories: allowanceKilocalories,
                        share: share,
                        restingIsEstimated: false,
                        intakeIsEstimated: false,
                        window: SyntheticScenarios.windowSinceMidnight(endingAt: evidence.evaluatedAt)
                    )
                ),
                reasonCodes: [reasonCode],
                isProvisional: false,
                ruleVersion: CheatMealAllowanceRule.ruleVersion
            )
        }

        static func revision(
            sequence: Int = 0,
            evidence: EvidenceSnapshot,
            decision: VerdictDecision,
            dishOutcome: PersistedDishOutcome
        ) -> SavedRevision {
            SavedRevision(
                id: UUID(),
                sequence: sequence,
                createdAt: evidence.evaluatedAt,
                decision: decision,
                evidence: evidence,
                catalogueVersion: DishCatalogue.version,
                dishOutcome: dishOutcome,
                narrationText: nil
            )
        }

        /// A dish match: balanced, today.
        static let dishMatch: SavedCase = {
            let day = evidence(SyntheticScenarios.modestAllowance, shiftedByDays: 0)
            return SavedCase(
                localDayKey: localDayKey(for: day),
                revisions: [
                    revision(
                        evidence: day,
                        decision: decision(category: .balanced, share: 0.27, reasonCode: .moderateAllowance, evidence: day),
                        dishOutcome: PersistedDishOutcome(
                            variantID: "dish.pasta.pesto",
                            family: .pasta,
                            alternativeVariantID: nil,
                            alternativeFamily: nil
                        )
                    ),
                ]
            )
        }()

        /// A treat day.
        static let treatDay: SavedCase = {
            let day = evidence(SyntheticScenarios.generousAllowance, shiftedByDays: 1)
            return SavedCase(
                localDayKey: localDayKey(for: day),
                revisions: [
                    revision(
                        evidence: day,
                        decision: decision(category: .treat, share: 0.45, reasonCode: .generousAllowance, evidence: day),
                        dishOutcome: PersistedDishOutcome(
                            variantID: "dish.burgers.blackBean",
                            family: .burgers,
                            alternativeVariantID: nil,
                            alternativeFamily: nil
                        )
                    ),
                ]
            )
        }()

        /// A light day.
        static let lightDay: SavedCase = {
            let day = evidence(SyntheticScenarios.slimAllowance, shiftedByDays: 2)
            return SavedCase(
                localDayKey: localDayKey(for: day),
                revisions: [
                    revision(
                        evidence: day,
                        decision: decision(category: .light, share: 0.12, reasonCode: .slimAllowance, evidence: day),
                        dishOutcome: PersistedDishOutcome(
                            variantID: "dish.lentilSalad.tomato",
                            family: .lentilSalad,
                            alternativeVariantID: nil,
                            alternativeFamily: nil
                        )
                    ),
                ]
            )
        }()

        /// A balanced day a month earlier, so History shows more than one month's section (WU-29-H).
        static let lastMonthDay: SavedCase = {
            let day = evidence(SyntheticScenarios.modestAllowance, shiftedByDays: 31)
            return SavedCase(
                localDayKey: localDayKey(for: day),
                revisions: [
                    revision(
                        evidence: day,
                        decision: decision(category: .balanced, share: 0.27, reasonCode: .moderateAllowance, evidence: day),
                        dishOutcome: PersistedDishOutcome(
                            variantID: "dish.riceBowls.tofu",
                            family: .riceBowls,
                            alternativeVariantID: nil,
                            alternativeFamily: nil
                        )
                    ),
                ]
            )
        }()

        /// A balanced day `days` back, filling the run between the light day and the month before, so
        /// History has more than seven consecutive days: the free window hides some and an owner
        /// sees a docket streak (D192, D193).
        static func fillerDay(shiftedByDays days: Int) -> SavedCase {
            let day = evidence(SyntheticScenarios.modestAllowance, shiftedByDays: days)
            return SavedCase(
                localDayKey: localDayKey(for: day),
                revisions: [
                    revision(
                        evidence: day,
                        decision: decision(category: .balanced, share: 0.27, reasonCode: .moderateAllowance, evidence: day),
                        dishOutcome: PersistedDishOutcome(
                            variantID: "dish.riceBowls.tofu",
                            family: .riceBowls,
                            alternativeVariantID: nil,
                            alternativeFamily: nil
                        )
                    ),
                ]
            )
        }

        /// Nine consecutive days ending on the evaluation day, then one a month earlier.
        static var all: [SavedCase] {
            [dishMatch, treatDay, lightDay] + (3 ... 8).map { fillerDay(shiftedByDays: $0) } + [lastMonthDay]
        }

        /// Only the month-old day: on the free tier every case is outside the window.
        static var olderThanTheWindow: [SavedCase] {
            [lastMonthDay]
        }

        /// The real store's key, zero-padded, so the free window reads these cases as it would
        /// saved ones (D193).
        private static func localDayKey(for evidence: EvidenceSnapshot) -> String {
            evidence.localDayKey
        }
    }
#endif
