//
//  LocalDayKeyTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 03/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// The one definition of "which local day is this instant" that case filing and the bribe jar
/// share (WU-30-C). The oracles are literal key strings worked out by hand from the time zones'
/// UTC offsets, never a second implementation of the key.
@Suite("Local day key", .tags(.unit, .domain))
struct LocalDayKeyTests {
    private func zone(_ identifier: String) throws -> TimeZone {
        try #require(TimeZone(identifier: identifier))
    }

    private func utcCalendar() throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try zone("UTC")
        return calendar
    }

    /// An instant given in UTC, so its local reading in another zone is a hand-checkable offset.
    private func utcInstant(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) throws -> Date {
        TestCalendar.date(year, month, day, hour, minute, calendar: try utcCalendar())
    }

    // MARK: - Daylight saving

    @Test(
        "Both ends of the 23-hour spring-forward day in Madrid key the same local day",
        .tags(.critical),
        arguments: [(0, 30), (1, 59), (3, 0), (23, 30)]
    )
    func springForwardDayIsOneDay(hour: Int, minute: Int) throws {
        // Given an instant on 2026-03-29 in Europe/Madrid, the day clocks jump 02:00 to 03:00
        let instant = TestCalendar.date(2026, 3, 29, hour, minute)

        // When
        let key = LocalDayKey.key(for: instant, in: try zone("Europe/Madrid"))

        // Then — oracle: the literal local date. Wrong implementation: derives the day from
        // `instant + 24h` arithmetic or from a UTC calendar, so 00:30 local lands on the 28th
        #expect(key == "2026-03-29")
    }

    @Test("The instant just before local midnight and just after fall on adjacent keys")
    func localMidnightIsTheBoundary() throws {
        // Given 23:59 on the 28th and 00:00 on the 29th, Madrid time, a minute apart
        let madrid = try zone("Europe/Madrid")
        let before = TestCalendar.date(2026, 3, 28, 23, 59)
        let after = TestCalendar.date(2026, 3, 29, 0, 0)

        // Then — wrong implementation: buckets by 86,400-second windows from some epoch
        #expect(LocalDayKey.key(for: before, in: madrid) == "2026-03-28")
        #expect(LocalDayKey.key(for: after, in: madrid) == "2026-03-29")
    }

    // MARK: - Time zones

    @Test("The same instant keys differently in zones on either side of the date line")
    func sameInstantDiffersAcrossZones() throws {
        // Given 12:00 UTC on 15 June 2026: 00:00 on the 16th in Auckland (UTC+12),
        // 05:00 on the 15th in Los Angeles (UTC-7)
        let instant = try utcInstant(2026, 6, 15, 12)

        // When
        let auckland = LocalDayKey.key(for: instant, in: try zone("Pacific/Auckland"))
        let losAngeles = LocalDayKey.key(for: instant, in: try zone("America/Los_Angeles"))

        // Then — wrong implementation: ignores the time zone argument (uses UTC or the device zone)
        #expect(auckland == "2026-06-16")
        #expect(losAngeles == "2026-06-15")
    }

    @Test("The year rolls over in the requested zone, not in UTC")
    func yearRollsOverLocally() throws {
        // Given 12:00 UTC on 31 Dec 2026, which is 01:00 on 1 Jan 2027 in Auckland (UTC+13 in summer)
        let instant = try utcInstant(2026, 12, 31, 12)

        // Then — wrong implementation: takes year, month and day from different sources
        #expect(LocalDayKey.key(for: instant, in: try zone("Pacific/Auckland")) == "2027-01-01")
        #expect(LocalDayKey.key(for: instant, in: try zone("UTC")) == "2026-12-31")
    }

    // MARK: - Format

    @Test("Single-digit months and days are zero padded")
    func keysAreZeroPadded() throws {
        // Given 5 January 2026 at midday in Madrid
        let key = LocalDayKey.key(for: TestCalendar.date(2026, 1, 5, 12), in: try zone("Europe/Madrid"))

        // Then — wrong implementation: "2026-1-5", which also sorts wrongly as a string
        #expect(key == "2026-01-05")
    }

    @Test("The key is ASCII digits and hyphens whatever the zone or season")
    func keyIsLocaleIndependent() throws {
        // Given instants across several zones, including ones a localized formatter would render
        // with non-ASCII digits or a non-Gregorian year (the device locale itself cannot be
        // injected, so the format is pinned instead)
        let instant = try utcInstant(2026, 11, 9, 9)
        let identifiers = ["Asia/Bangkok", "Asia/Tehran", "Asia/Kolkata", "Europe/Madrid"]

        for identifier in identifiers {
            // When
            let key = LocalDayKey.key(for: instant, in: try zone(identifier))

            // Then — wrong implementation: a locale-sensitive formatter ("2569-11-09" in a Buddhist
            // calendar, Eastern Arabic digits) rather than a Gregorian "yyyy-MM-dd"
            #expect(key.count == 10, "\(identifier) produced \"\(key)\"")
            #expect(key.hasPrefix("2026-11-"), "\(identifier) produced \"\(key)\"")
            #expect(key.allSatisfy { $0.isASCII }, "\(identifier) produced \"\(key)\"")
        }
    }
}
