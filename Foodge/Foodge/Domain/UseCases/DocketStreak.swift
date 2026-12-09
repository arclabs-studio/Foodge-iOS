//
//  DocketStreak.swift
//  Foodge
//
//  Created by ARC Labs Studio on 09/12/2026.
//

import Foundation

/// How many local days in a row the person has come before the judge (D192).
///
/// It counts verdicts requested — the ritual — and never a category or a dish: a count of what
/// someone ate is a score, which the voice rules keep off food (D118).
enum DocketStreak {
    /// The run of consecutive local days in `dayKeys` that ends today, or yesterday when today has
    /// no case yet, so the run does not look broken before tonight's verdict. `0` when neither day
    /// has a case.
    ///
    /// Each step back goes through `calendar`, never `86 400` seconds, and each day's key comes from
    /// ``LocalDayKey`` in `calendar`'s time zone. Case keys use the time zone of their evidence, so
    /// after travel a day can shift — the same accepted limit as D188.
    static func current(dayKeys: Set<String>, today: Date, calendar: Calendar) -> Int {
        let startOfToday = calendar.startOfDay(for: today)
        var day: Date? = dayKeys.contains(key(for: startOfToday, in: calendar))
            ? startOfToday
            : calendar.date(byAdding: .day, value: -1, to: startOfToday)

        // Each pass consumes a different day's key, so the loop ends within `dayKeys.count` passes.
        var count = 0
        while let current = day, dayKeys.contains(key(for: current, in: calendar)) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: current)
        }
        return count
    }

    private static func key(for date: Date, in calendar: Calendar) -> String {
        LocalDayKey.key(for: date, in: calendar.timeZone)
    }
}
