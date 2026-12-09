//
//  LocalDayKey.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Foundation

/// The single place a local-day key is derived — `"yyyy-MM-dd"` for the day an instant falls on in a
/// given time zone.
///
/// One source of truth for "which day is this": the case store files a case under it, and a bribe is
/// matched to a case by the same string (D186), so the two can never disagree about a day.
enum LocalDayKey {
    /// Gregorian, in `timeZone`. Never the device's calendar or locale: this is an internal key, not
    /// user-facing text.
    static func key(for date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = zeroPadded(components.year ?? 0, width: 4)
        let month = zeroPadded(components.month ?? 0, width: 2)
        let day = zeroPadded(components.day ?? 0, width: 2)
        return "\(year)-\(month)-\(day)"
    }

    /// Zero-pads without a locale-sensitive formatter — this key is internal storage, not
    /// user-facing text, and must never vary with the device's locale. Assumes `value` is
    /// non-negative, true for every `year`/`month`/`day` component the Gregorian calendar
    /// produces for a date in this app's lifetime.
    private static func zeroPadded(_ value: Int, width: Int) -> String {
        let digits = String(value)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }
}
