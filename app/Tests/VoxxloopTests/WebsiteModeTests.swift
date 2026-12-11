import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct WebsiteModeTests {
    @Test(
        arguments: [
            ("https://www.Claude.ai/new", "claude.ai"),
            ("outlook.office.com/mail/", "outlook.office.com"),
            ("  app.slack.com  ", "app.slack.com"),
            ("localhost", nil),
            ("", nil),
        ] as [(String, String?)])
    func entriesAreNormalisedToHosts(_ entry: String, _ expected: String?) {
        #expect(WebsiteHost.normalized(entry) == expected)
    }

    @Test func subdomainsMatchButLookalikesDoNot() {
        #expect(WebsiteHost.host("app.langdock.com", matches: "langdock.com"))
        #expect(WebsiteHost.host("langdock.com", matches: "langdock.com"))
        #expect(!WebsiteHost.host("notlangdock.com", matches: "langdock.com"))
    }

    @Test func aWebsiteWinsOverTheBrowsersMode() {
        let store = ModeStore(file: nil)
        let chrome = "com.google.Chrome"
        #expect(store.mode(forBundleID: chrome).id == Mode.defaultID)
        #expect(store.mode(forBundleID: chrome, url: URL(string: "https://claude.ai/new")).id == Mode.agentPrompt.id)
        #expect(
            store.mode(forBundleID: chrome, url: URL(string: "https://outlook.office.com/mail/")).id == Mode.email.id)
        #expect(store.mode(forBundleID: chrome, url: URL(string: "https://example.com")).id == Mode.defaultID)
    }

    @Test func theMostSpecificWebsiteWins() throws {
        let store = ModeStore(file: nil)
        var message = try #require(store.mode(id: Mode.message.id))
        message.websites.append("chat.langdock.com")
        store.update(message)
        let url = URL(string: "https://chat.langdock.com/x")
        #expect(store.mode(forBundleID: nil, url: url).id == Mode.message.id)
        #expect(store.mode(forBundleID: nil, url: URL(string: "https://app.langdock.com")).id == Mode.agentPrompt.id)
    }

    @Test func aWebsiteBelongsToOneModeOnly() throws {
        let store = ModeStore(file: nil)
        var message = try #require(store.mode(id: Mode.message.id))
        message.websites.append("https://Outlook.office.com/")
        store.update(message)
        #expect(store.mode(id: Mode.email.id)?.websites.contains("outlook.office.com") == false)
    }

    @Test func modesSavedBeforeWebsitesGetTheBuiltInOnes() throws {
        let old =
            #"[{"id":"email","name":"Email","bundleIDs":[],"insertion":"paste","polish":true,"instructions":"","contextUse":"instruction"},{"id":"mine","name":"Mine","bundleIDs":[],"insertion":"paste","polish":true,"instructions":"","contextUse":"reference"}]"#
        let modes = try JSONDecoder().decode([Mode].self, from: Data(old.utf8))
        #expect(modes[0].websites == Mode.email.websites)
        #expect(modes[1].websites.isEmpty)
    }

    @Test func theResolverReadsTheAddressOnlyInBrowsers() {
        var reads = 0
        let store = ModeStore(file: nil)
        let inMail = FrontmostAppModeResolver(
            store: store, frontmostBundleID: { "com.apple.mail" },
            frontmostURL: {
                reads += 1
                return nil
            })
        #expect(inMail.currentMode().id == Mode.email.id)
        #expect(reads == 0)

        let inChrome = FrontmostAppModeResolver(
            store: store, frontmostBundleID: { "com.google.Chrome" },
            frontmostURL: { URL(string: "https://web.whatsapp.com/") })
        #expect(inChrome.currentMode().id == Mode.message.id)
    }
}
