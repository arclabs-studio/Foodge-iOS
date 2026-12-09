//
//  HistoryWindow.swift
//  Foodge
//
//  Created by ARC Labs Studio on 09/12/2026.
//

import Foundation

/// Which saved cases History shows: the last seven local days on the free tier, every case to a
/// Foodge+ owner (D155, D193).
///
/// A read-time rule, never a store change: the caller keeps every case it fetched and only draws
/// ``Result/visible``. A refund hides older cases again and a repurchase shows them, with nothing
/// written in between.
enum HistoryWindow {
    /// Today plus the six local days before it.
    static let freeDays = 7

    /// The cases to draw, and whether the free window left any out.
    struct Result: Hashable, Sendable {
        /// In the order they were given.
        let visible: [SavedCase]
        /// `true` only on the free tier, and only when at least one case is outside the window.
        let hasHiddenCases: Bool
    }

    /// Applies the window to `cases`.
    ///
    /// The first day of the window is found by stepping back through `calendar`, never by
    /// subtracting `86 400 × n` seconds, so a week with a daylight-saving change still has seven
    /// days. Its key comes from ``LocalDayKey`` in `calendar`'s time zone; a case is kept when its
    /// key has the zero-padded `yyyy-MM-dd` shape and does not sort before that first day. The
    /// shape check is what makes the string comparison a day comparison. A key without that shape
    /// cannot be shown to fall inside the window, so it is hidden on the free tier; an owner still
    /// sees it.
    static func apply(
        _ cases: [SavedCase],
        ownsCaseFile: Bool,
        today: Date,
        calendar: Calendar
    ) -> Result {
        if ownsCaseFile {
            return Result(visible: cases, hasHiddenCases: false)
        }

        let startOfToday = calendar.startOfDay(for: today)
        guard let firstDay = calendar.date(byAdding: .day, value: -(freeDays - 1), to: startOfToday) else {
            // Documented-unreachable for a Gregorian-compatible calendar; showing nothing hides
            // nothing for good, because every case is still in the store.
            return Result(visible: [], hasHiddenCases: !cases.isEmpty)
        }
        let cutoff = LocalDayKey.key(for: firstDay, in: calendar.timeZone)

        let visible = cases.filter { isPaddedDayKey($0.localDayKey) && $0.localDayKey >= cutoff }
        return Result(visible: visible, hasHiddenCases: visible.count < cases.count)
    }

    /// Four digits, a hyphen, two digits, a hyphen, two digits — ASCII digits only, so the key
    /// sorts in day order as a string.
    private static func isPaddedDayKey(_ key: String) -> Bool {
        let characters = Array(key.utf8)
        guard characters.count == 10 else { return false }
        return characters.indices.allSatisfy { index in
            index == 4 || index == 7
                ? characters[index] == UInt8(ascii: "-")
                : (UInt8(ascii: "0") ... UInt8(ascii: "9")).contains(characters[index])
        }
    }
}
