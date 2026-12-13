//
//  AppDependencies.swift
//  Foodge
//
//  Created by ARC Labs Studio on 19/09/2026.
//

import Foundation
import SwiftData

/// Everything the app's screens need, in Domain terms.
///
/// The composition root builds one of these; nothing in Presentation ever names a concrete Data
/// type, which is what keeps the dependency direction one-way.
struct AppDependencies: Sendable {
    let authorization: any HealthAuthorizing
    let evidence: any HealthEvidenceProvider
    let store: any PreferencesStore
    let caseStore: any CaseStore
    let clock: any EvaluationClock
    let narrator: any VerdictNarrator
    let reminders: any ReminderService
    let localData: any LocalDataErasing
    let entitlements: any EntitlementProviding

    init(
        authorization: any HealthAuthorizing,
        evidence: any HealthEvidenceProvider,
        store: any PreferencesStore,
        caseStore: any CaseStore,
        clock: any EvaluationClock,
        narrator: any VerdictNarrator,
        reminders: any ReminderService,
        localData: any LocalDataErasing,
        entitlements: any EntitlementProviding
    ) {
        self.authorization = authorization
        self.evidence = evidence
        self.store = store
        self.caseStore = caseStore
        self.clock = clock
        self.narrator = narrator
        self.reminders = reminders
        self.localData = localData
        self.entitlements = entitlements
    }

    /// Builds the onboarding view model from these dependencies.
    ///
    /// The assembly lives here, in the composition root, rather than as an initializer on the
    /// view model: `AppDependencies` is an App-layer type, and Presentation may not name it
    /// (D34). Presentation only ever sees the four Domain protocols.
    @MainActor
    func makeOnboardingViewModel() -> OnboardingViewModel {
        OnboardingViewModel(
            authorization: authorization,
            evidence: evidence,
            store: store,
            clock: clock
        )
    }

    /// Builds the Today view model from these dependencies.
    @MainActor
    func makeTodayViewModel() -> TodayViewModel {
        TodayViewModel(
            evidence: evidence,
            preferences: store,
            caseStore: caseStore,
            clock: clock,
            narrator: narrator
        )
    }

    /// Builds the History view model from these dependencies.
    @MainActor
    func makeHistoryViewModel() -> HistoryViewModel {
        HistoryViewModel(caseStore: caseStore, clock: clock)
    }

    /// Builds the Settings view model from these dependencies.
    @MainActor
    func makeSettingsViewModel() -> SettingsViewModel {
        SettingsViewModel(
            store: store,
            reminders: reminders,
            localData: localData,
            clock: clock
        )
    }

    /// Builds the Foodge+ view model from these dependencies.
    @MainActor
    func makeFoodgePlusViewModel() -> FoodgePlusViewModel {
        FoodgePlusViewModel(entitlements: entitlements)
    }

    /// Builds the court-standing view model from these dependencies.
    @MainActor
    func makeCourtStandingViewModel() -> CourtStandingViewModel {
        CourtStandingViewModel(caseStore: caseStore)
    }

    /// The real thing: HealthKit, the on-disk store, the device's own clock and StoreKit.
    ///
    /// `store`, `caseStore` and `localData` share one `PersistenceActor` over the container — it
    /// already conforms to all three protocols, and separate actors over the same
    /// `ModelContainer` would race needlessly.
    ///
    /// `entitlements` is passed in rather than built here because `AppLaunch` owns it: the
    /// listener it starts must outlive any one session and start exactly once (D161).
    init(container: ModelContainer, entitlements: any EntitlementProviding) {
        let persistence = PersistenceActor(modelContainer: container)
        self.init(
            authorization: HealthAuthorizationService(),
            evidence: HealthEvidenceReader(source: HealthKitSampleSource()),
            store: persistence,
            caseStore: persistence,
            clock: SystemClock(),
            narrator: Self.liveNarrator(),
            reminders: LocalReminderService(centre: UserNotificationCentre()),
            localData: persistence,
            entitlements: entitlements
        )
    }

    /// The real narration chain, built in one place.
    ///
    /// Read outside in: the budget is enforced first, so a slow generation is cancelled rather
    /// than validated late; validation then stands between the model and everything above it.
    /// Splitting the chain this way is what makes the timeout, malformed output, invented numbers
    /// and note-echo paths testable off-device.
    ///
    /// Extracted because demonstration mode uses the **same** chain rather than a stub — proving
    /// genuine on-device narration is part of what the demonstration is for — and a second copy of
    /// this assembly is exactly the drift D63/D70/D71 exist to stop (D102).
    static func liveNarrator() -> any VerdictNarrator {
        DeadlineNarrator(
            budget: .seconds(8),
            wrapped: ValidatingNarrator(wrapped: FoundationModelsNarrator())
        )
    }
}
