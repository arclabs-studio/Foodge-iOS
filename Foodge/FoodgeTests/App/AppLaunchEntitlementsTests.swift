//
//  AppLaunchEntitlementsTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 01/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// `AppLaunch` starts the live entitlement listener, and starts it once (WU-30-A).
///
/// The oracle is the fake source's subscription counter plus a pushed record that only a running
/// listener can finish. The fixture gives each subscription its own stream, so a second listener
/// would finish every pushed record a second time.
@Suite("App launch entitlements", .tags(.integration, .critical), .timeLimit(.minutes(1)))
@MainActor
struct AppLaunchEntitlementsTests {
    private func makeSUT() -> (
        launch: AppLaunch,
        source: FixtureTransactionSource,
        service: StoreKitEntitlementService,
        counter: FinishCounter
    ) {
        let source = FixtureTransactionSource()
        let service = StoreKitEntitlementService(source: source, calendar: TestCalendar.madrid)
        let url = TemporaryStore.makeURL()
        let launch = AppLaunch(
            openLive: { try ContainerFactory.make(at: url) },
            liveEntitlements: service
        )
        return (launch, source, service, FinishCounter())
    }

    /// Pushes a verified record and waits for the broadcast that follows its handling, which
    /// proves a listener is running and has subscribed.
    private func proveListening(
        source: FixtureTransactionSource,
        service: StoreKitEntitlementService,
        counter: FinishCounter,
        id: String
    ) async {
        let stream = await service.updates()
        await source.push(
            FixtureTransactionSource.record(id: id, productID: StoreProductID.bribeSmall, counter: counter)
        )
        // Finish precedes broadcast (D174), so the first value proves the record was handled.
        // No listener means no value, and the suite's time limit fails the test.
        for await _ in stream {
            break
        }
    }

    @Test("Loading the live session starts the listener")
    func loadStartsTheListener() async {
        // Given
        let (launch, source, service, counter) = makeSUT()

        // When
        await launch.load()
        await proveListening(source: source, service: service, counter: counter, id: "a")

        // Then — wrong implementation: AppLaunch never calls startListening
        #expect(await source.updatesSubscriptionCount == 1)
        #expect(await counter.count(for: "a") == 1)
    }

    @Test("Retrying and loading again does not open a second subscription")
    func retryThenLoadListensOnce() async {
        // Given a loaded launch
        let (launch, source, service, counter) = makeSUT()
        await launch.load()

        // When it is reset and loaded again
        launch.retry()
        await launch.load()
        await proveListening(source: source, service: service, counter: counter, id: "a")

        // Then — wrong implementation: load() starts the listener without an idempotence guard
        #expect(await source.updatesSubscriptionCount == 1)
        #expect(await counter.count(for: "a") == 1)
    }

    @Test("Entering and leaving a demonstration does not open another subscription")
    func demonstrationDoesNotRelisten() async {
        // Given a loaded live session
        let (launch, source, service, counter) = makeSUT()
        await launch.load()

        // When a demonstration starts and is exited
        await launch.startDemonstration(.modestAllowance)
        launch.exitDemonstration()
        await proveListening(source: source, service: service, counter: counter, id: "a")

        // Then
        #expect(await source.updatesSubscriptionCount == 1)
        #expect(await counter.count(for: "a") == 1)
    }

    @Test("The live listener keeps running while a demonstration is on screen")
    func listenerSurvivesADemonstration() async {
        // Given a demonstration running over a live session
        let (launch, source, service, counter) = makeSUT()
        await launch.load()
        await launch.startDemonstration(.modestAllowance)

        // When a purchase completes meanwhile
        await proveListening(source: source, service: service, counter: counter, id: "a")

        // Then — wrong implementation: stopListening on entering a demonstration would leave an
        // unfinished transaction
        #expect(await counter.count(for: "a") == 1)
    }
}
