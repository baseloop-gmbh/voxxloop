import Foundation
import Testing

/// Every user-facing string ships in English and German. Reads the catalogs from the
/// source tree, so a missing German translation fails here and not in front of a user.
struct StringCatalogTests {
    private static let resources = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../Sources/Voiceloop/Resources")
        .standardized

    @Test(arguments: ["Localizable.xcstrings", "InfoPlist.xcstrings"])
    func everyStringHasAGermanTranslation(_ catalog: String) throws {
        let data = try Data(contentsOf: Self.resources.appending(path: catalog))
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try #require(json["strings"] as? [String: [String: Any]])
        #expect(!strings.isEmpty)

        for (key, entry) in strings where entry["shouldTranslate"] as? Bool != false {
            let localizations = entry["localizations"] as? [String: Any]
            let german = localizations?["de"] as? [String: Any]
            let unit = german?["stringUnit"] as? [String: Any]
            #expect(unit?["state"] as? String == "translated", "\(key) has no German translation")
            #expect((unit?["value"] as? String)?.isEmpty == false, "\(key) has an empty German translation")
        }
    }
}
