import Testing

@testable import Voxxloop

struct AppUpdaterTests {
    @Test func updatesNeedAnHTTPSFeedAndAPublicKey() {
        let feed = "https://github.com/baseloop-gmbh/voxxloop/releases/latest/download/appcast.xml"
        #expect(AppUpdater.isConfigured(info: ["SUFeedURL": feed, "SUPublicEDKey": "abc="]))
        #expect(!AppUpdater.isConfigured(info: ["SUFeedURL": feed, "SUPublicEDKey": ""]))
        #expect(!AppUpdater.isConfigured(info: ["SUFeedURL": "http://example.com/a.xml", "SUPublicEDKey": "abc="]))
        #expect(!AppUpdater.isConfigured(info: [:]))
    }
}
