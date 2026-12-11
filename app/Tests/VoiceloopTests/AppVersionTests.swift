import Foundation
import Testing

@testable import Voiceloop

struct AppVersionTests {
    @Test func readsVersionAndBuildFromInfoDictionary() {
        let version = AppVersion(infoDictionary: [
            "CFBundleShortVersionString": "1.2.3",
            "CFBundleVersion": "42",
        ])

        #expect(version == AppVersion(marketing: "1.2.3", build: "42"))
        #expect(version.description == "1.2.3 (42)")
    }

    @Test func fallsBackWhenKeysAreMissing() {
        let version = AppVersion(infoDictionary: [:])

        #expect(version.description == "0.0.0 (0)")
    }

    @Test func fallsBackWhenValuesAreBlankOrNotStrings() {
        let version = AppVersion(infoDictionary: [
            "CFBundleShortVersionString": "  ",
            "CFBundleVersion": 7,
        ])

        #expect(version.description == "0.0.0 (0)")
    }

    @Test func appBundleHasAVersion() {
        let version = AppVersion(infoDictionary: Bundle.main.infoDictionary ?? [:])

        #expect(version.marketing != "0.0.0")
    }
}
