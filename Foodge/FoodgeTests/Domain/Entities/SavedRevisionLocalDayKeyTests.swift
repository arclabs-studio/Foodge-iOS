//
//  SavedRevisionLocalDayKeyTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 03/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// A revision files under the day it was decided in, in the time zone it was decided in, so a bribe
/// bought that day lines up with the case it decorates.
@Suite("Saved revision local day key", .tags(.unit, .domain))
struct SavedRevisionLocalDayKeyTests {
    private func makeSUT(evaluatedAt: Date, timeZoneIdentifier: String) -> SavedRevision {
        SavedRevision(
            id: UUID(),
            sequence: 0,
            // A different instant from the evidence's, so an implementation reading `createdAt`
            // gets the wrong day
            createdAt: evaluatedAt.addingTimeInterval(-30 * 86_400),
            decision: VerdictDecision(
                category: .balanced,
                basis: .provisional,
                reasonCodes: [.checkInSkipped],
                isProvisional: true,
                ruleVersion: "1.0.0"
            ),
            evidence: EvidenceSnapshot(
                evaluatedAt: evaluatedAt,
                timeZoneIdentifier: timeZoneIdentifier,
                today: .empty,
                availability: .readable(missing: [])
            ),
            catalogueVersion: "1.0.0",
            dishOutcome: PersistedDishOutcome(
                variantID: "a", family: .pasta, alternativeVariantID: nil, alternativeFamily: nil
            ),
            narrationText: nil
        )
    }

    /// 23:30 UTC on 14 June 2026: still the 14th in UTC and Los Angeles, already the 15th in
    /// Madrid (UTC+2) and the 15th 11:30 in Auckland.
    private var lateUTCInstant: Date {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        return TestCalendar.date(2026, 6, 14, 23, 30, calendar: utc)
    }

    @Test(
        "The key is the evidence's own local day",
        .tags(.critical),
        arguments: [
            ("Europe/Madrid", "2026-06-15"),
            ("America/Los_Angeles", "2026-06-14"),
            ("Pacific/Auckland", "2026-06-15")
        ]
    )
    func usesTheEvidenceTimeZone(identifier: String, expectedKey: String) {
        // Given the same instant recorded in different zones
        let sut = makeSUT(evaluatedAt: lateUTCInstant, timeZoneIdentifier: identifier)

        // Then — oracle: hand-computed local dates. Wrong implementation: uses the device or UTC
        // zone, which gives one answer for every row
        #expect(sut.localDayKey == expectedKey)
    }

    @Test("An unparseable zone identifier falls back to GMT")
    func unknownZoneFallsBackToGMT() {
        // Given a stored identifier no time zone answers to
        let sut = makeSUT(evaluatedAt: lateUTCInstant, timeZoneIdentifier: "Not/AZone")

        // Then — GMT reads 23:30 on the 14th. Wrong implementation: crashes, or falls back to the
        // device zone (the 15th in any zone east of UTC)
        #expect(sut.localDayKey == "2026-06-14")
    }
}
