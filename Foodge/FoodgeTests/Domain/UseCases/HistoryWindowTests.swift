//
//  HistoryWindowTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 09/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// The free case-file window is "today and the six local days before it" — a calendar rule, not a
/// 144-hour one. These pin the edge, the daylight-saving week and the owner bypass.
@Suite("History window", .tags(.unit, .critical, .domain))
struct HistoryWindowTests {
    private let calendar = TestCalendar.madrid

    private func makeCase(_ key: String) -> SavedCase {
        SavedCase(localDayKey: key, revisions: [])
    }

    private func keys(_ result: HistoryWindow.Result) -> [String] {
        result.visible.map(\.localDayKey)
    }

    @Test("The free window is seven days: today-6 is in and today-7 is out")
    func boundaryIsInclusiveAtSixDaysBack() {
        // Given cases on today, today-6 and today-7 (18 Sep 2026)
        let today = TestCalendar.date(2026, 9, 18, 19, 30)
        let cases = [makeCase("2026-09-18"), makeCase("2026-09-12"), makeCase("2026-09-11")]

        // When a free person's window is applied
        let result = HistoryWindow.apply(cases, ownsCaseFile: false, today: today, calendar: calendar)

        // Then the cutoff day itself is kept (kills `>` for `>=`) and the day before it is hidden
        #expect(keys(result) == ["2026-09-18", "2026-09-12"])
        #expect(result.hasHiddenCases)
    }

    /// Madrid springs forward on 29 Mar 2026, so that local day is 23 hours long. Subtracting
    /// `6 * 86_400` seconds from local midnight of a later day therefore lands one hour early, i.e.
    /// at 23:00 on the day BEFORE the true cutoff, and the naive cutoff key is one day too old.
    /// Each row picks a `today` after the jump with its outgoing day exactly at that naive key:
    /// - today 30 Mar 00:30 -> true cutoff 24 Mar, naive key 23 Mar
    /// - today  3 Apr 00:30 -> true cutoff 28 Mar, naive key 27 Mar
    /// - today  4 Apr 00:30 -> true cutoff 29 Mar, naive key 28 Mar
    @Test(
        "Across the spring-forward week the cutoff is calendar days, not 86 400 s",
        arguments: [
            (TestCalendar.date(2026, 3, 30, 0, 30), "2026-03-24", "2026-03-23"),
            (TestCalendar.date(2026, 4, 3, 0, 30), "2026-03-28", "2026-03-27"),
            (TestCalendar.date(2026, 4, 4, 0, 30), "2026-03-29", "2026-03-28"),
        ]
    )
    func daylightSavingWeekUsesCalendarDays(today: Date, lastVisibleKey: String, firstHiddenKey: String) {
        // Given a case on the true cutoff day and one on the day a seconds-based cutoff would wrongly admit
        let cases = [makeCase(lastVisibleKey), makeCase(firstHiddenKey)]

        // When the free window is applied
        let result = HistoryWindow.apply(cases, ownsCaseFile: false, today: today, calendar: calendar)

        // Then only the true cutoff day is visible
        #expect(keys(result) == [lastVisibleKey])
        #expect(result.hasHiddenCases)
    }

    @Test("An owner sees every case and nothing is reported hidden")
    func ownerSeesEverything() {
        // Given cases from today back to a year ago
        let today = TestCalendar.date(2026, 9, 18, 19, 30)
        let cases = [makeCase("2026-09-18"), makeCase("2026-09-01"), makeCase("2025-09-18")]

        // When an owner's window is applied
        let result = HistoryWindow.apply(cases, ownsCaseFile: true, today: today, calendar: calendar)

        // Then all are visible
        #expect(result.visible == cases)
        #expect(result.hasHiddenCases == false)
    }

    @Test("Nothing hidden when every case is recent, even for a free person")
    func noHiddenCasesWhenAllRecent() {
        // Given only cases inside the window
        let today = TestCalendar.date(2026, 9, 18, 19, 30)
        let cases = [makeCase("2026-09-18"), makeCase("2026-09-14"), makeCase("2026-09-12")]

        // When the free window is applied
        let result = HistoryWindow.apply(cases, ownsCaseFile: false, today: today, calendar: calendar)

        // Then everything is visible and the flag is false
        #expect(result.visible == cases)
        #expect(result.hasHiddenCases == false)
    }

    @Test("A future-dated case is not hidden by the window", .tags(.unit))
    func futureKeyIsKept() {
        // Given a case a day after today (a clock change on another device)
        let today = TestCalendar.date(2026, 9, 18, 19, 30)
        let cases = [makeCase("2026-09-19")]

        // When the free window is applied
        let result = HistoryWindow.apply(cases, ownsCaseFile: false, today: today, calendar: calendar)

        // Then it stays visible: the rule only has a lower bound
        #expect(keys(result) == ["2026-09-19"])
    }

    @Test("An unreadable key is hidden for free and shown for an owner", arguments: ["2026-9-18", "garbage", ""])
    func unreadableKeys(key: String) {
        // Given a readable recent case and one with an unreadable key
        // (a non-padded key would compare as text and sort wrongly, so it must not slip through)
        let today = TestCalendar.date(2026, 9, 18, 19, 30)
        let cases = [makeCase("2026-09-18"), makeCase(key)]

        // When both windows are applied
        let free = HistoryWindow.apply(cases, ownsCaseFile: false, today: today, calendar: calendar)
        let owner = HistoryWindow.apply(cases, ownsCaseFile: true, today: today, calendar: calendar)

        // Then free hides it and says so; the owner keeps it
        #expect(keys(free) == ["2026-09-18"])
        #expect(free.hasHiddenCases)
        #expect(owner.visible == cases)
        #expect(owner.hasHiddenCases == false)
    }

    @Test("Input order is preserved, whatever the order of the keys")
    func orderIsPreserved() {
        // Given recent cases deliberately not sorted
        let today = TestCalendar.date(2026, 9, 18, 19, 30)
        let cases = [makeCase("2026-09-14"), makeCase("2026-09-18"), makeCase("2026-09-01"), makeCase("2026-09-16")]

        // When the free window is applied
        let result = HistoryWindow.apply(cases, ownsCaseFile: false, today: today, calendar: calendar)

        // Then the survivors keep their relative order
        #expect(keys(result) == ["2026-09-14", "2026-09-18", "2026-09-16"])
    }

    @Test("No cases gives an empty window with nothing hidden", arguments: [true, false])
    func emptyInput(ownsCaseFile: Bool) {
        // Given no cases
        let today = TestCalendar.date(2026, 9, 18, 19, 30)

        // When the window is applied
        let result = HistoryWindow.apply([], ownsCaseFile: ownsCaseFile, today: today, calendar: calendar)

        // Then it is empty and reports nothing hidden
        #expect(result.visible.isEmpty)
        #expect(result.hasHiddenCases == false)
    }
}
