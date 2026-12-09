//
//  DocketStreakTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 09/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// The streak is consecutive local days with a saved case, ending today — or yesterday while today
/// is still to come, so opening the app in the morning does not zero a live run.
@Suite("Docket streak", .tags(.unit, .critical, .domain))
struct DocketStreakTests {
    private let calendar = TestCalendar.madrid
    private let today = TestCalendar.date(2026, 9, 18, 19, 30)

    @Test("Consecutive days ending today are counted")
    func consecutiveDaysEndingToday() {
        // Given four consecutive days ending today
        let keys: Set = ["2026-09-18", "2026-09-17", "2026-09-16", "2026-09-15"]

        // When the streak is read
        let streak = DocketStreak.current(dayKeys: keys, today: today, calendar: calendar)

        // Then it is four
        #expect(streak == 4)
    }

    @Test("A gap ends the run")
    func gapEndsTheRun() {
        // Given today and yesterday, a hole, then older days
        let keys: Set = ["2026-09-18", "2026-09-17", "2026-09-15", "2026-09-14", "2026-09-13"]

        // When the streak is read
        let streak = DocketStreak.current(dayKeys: keys, today: today, calendar: calendar)

        // Then only the run touching today counts
        #expect(streak == 2)
    }

    @Test("A missing today counts from yesterday")
    func missingTodayCountsFromYesterday() {
        // Given three days ending yesterday and nothing today
        let keys: Set = ["2026-09-17", "2026-09-16", "2026-09-15"]

        // When the streak is read
        let streak = DocketStreak.current(dayKeys: keys, today: today, calendar: calendar)

        // Then the run is still alive and counts three
        #expect(streak == 3)
    }

    @Test("Neither today nor yesterday gives zero, however long an older run was")
    func staleRunIsZero() {
        // Given a long run that ended two days ago
        let keys: Set = ["2026-09-16", "2026-09-15", "2026-09-14", "2026-09-13"]

        // When the streak is read
        let streak = DocketStreak.current(dayKeys: keys, today: today, calendar: calendar)

        // Then it is broken
        #expect(streak == 0)
    }

    @Test("Only today present counts one")
    func onlyToday() {
        // Given a single case today
        let streak = DocketStreak.current(dayKeys: ["2026-09-18"], today: today, calendar: calendar)

        // Then the streak is one
        #expect(streak == 1)
    }

    @Test("A run crosses the spring-forward night without losing the 23-hour day")
    func acrossTheDaylightSavingNight() {
        // Given Madrid days 28, 29 and 30 March 2026 (29 Mar is 23 hours long) and today early on the 30th.
        // Stepping back with 86 400 s from local midnight of the 30th would land on 28 Mar 23:00 and
        // skip the 29th entirely.
        let now = TestCalendar.date(2026, 3, 30, 0, 30)
        let keys: Set = ["2026-03-28", "2026-03-29", "2026-03-30"]

        // When the streak is read
        let streak = DocketStreak.current(dayKeys: keys, today: now, calendar: calendar)

        // Then all three days count
        #expect(streak == 3)
    }

    @Test("A run crosses the month boundary")
    func acrossMonthBoundary() {
        // Given days either side of 1 October
        let now = TestCalendar.date(2026, 10, 2, 12, 0)
        let streak = DocketStreak.current(
            dayKeys: ["2026-10-02", "2026-10-01", "2026-09-30", "2026-09-29"], today: now, calendar: calendar
        )

        // Then the month change does not break it
        #expect(streak == 4)
    }

    @Test("No days gives zero")
    func emptyIsZero() {
        #expect(DocketStreak.current(dayKeys: [], today: today, calendar: calendar) == 0)
    }

    @Test("Unreadable keys are ignored rather than counted or crashing")
    func unreadableKeysAreIgnored() {
        // Given a real two-day run mixed with junk keys
        let keys: Set = ["2026-09-18", "2026-09-17", "garbage", "", "2026-9-16"]

        // When the streak is read
        let streak = DocketStreak.current(dayKeys: keys, today: today, calendar: calendar)

        // Then the non-padded key does not extend the run
        #expect(streak == 2)
    }
}
