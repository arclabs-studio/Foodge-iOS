//
//  PurchaseFailureCopyTests.swift
//  FoodgeTests
//
//  Created by ARC Labs Studio on 04/12/2026.
//

@testable import Foodge
import Foundation
import Testing

/// The purchase-failure alert's two strings, keyed by their literal English source so the suite
/// does not depend on `PurchaseFailureAlert`, which carries them. The oracle is the built
/// `es.lproj`, as in `BribeCopyLocalizationTests`.
@Suite("Purchase failure copy", .tags(.integration))
struct PurchaseFailureCopyTests {
    private static let spanishStrings: [String: String] = {
        guard
            let lprojURL = Bundle.main.url(forResource: "es", withExtension: "lproj"),
            let dictionary = NSDictionary(
                contentsOf: lprojURL.appendingPathComponent("Localizable.strings")
            ) as? [String: String]
        else {
            return [:]
        }
        return dictionary
    }()

    @Test(
        "The alert's strings ship their agreed Spanish",
        arguments: [
            ("Purchase not completed", "Compra no completada"),
            (
                "The App Store couldn\u{2019}t complete the purchase. Try again later.",
                "El App Store no ha podido completar la compra. Int\u{e9}ntalo m\u{e1}s tarde."
            )
        ]
    )
    func spanishCopy(english: String, spanish: String) throws {
        try #require(!Self.spanishStrings.isEmpty, "es.lproj/Localizable.strings could not be read")
        #expect(Self.spanishStrings[english] == spanish)
    }
}
