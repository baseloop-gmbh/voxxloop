import Foundation
import Testing

/// User-facing strings ship in English and German from the start.
struct LocalizationTests {
    @Test(arguments: ["en", "de"])
    func appBundleContainsLocalization(_ language: String) {
        #expect(Bundle.main.localizations.contains(language))
    }

    @Test func quitItemIsTranslatedToGerman() throws {
        let path = try #require(Bundle.main.path(forResource: "de", ofType: "lproj"))
        let german = try #require(Bundle(path: path))

        let value = german.localizedString(forKey: "Quit voiceloop", value: nil, table: nil)

        #expect(value == "voiceloop beenden")
    }
}
