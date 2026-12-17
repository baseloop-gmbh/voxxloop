import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct AgentAccessTests {
    private let defaults = UserDefaults(suiteName: "AgentAccessTests-\(UUID())") ?? .standard

    @Test func offByDefaultAndReadByTheServerAsSet() {
        let settings = AgentAccessSettings(defaults: defaults)
        #expect(AgentAccessRules(defaults: defaults) == AgentAccessRules())

        settings.isEnabled = true
        settings.setReadable(false, "message")
        #expect(AgentAccessRules(defaults: defaults) == AgentAccessRules(isEnabled: true, hiddenModeIDs: ["message"]))
        #expect(!AgentAccessSettings(defaults: defaults).isReadable("message"))

        settings.setReadable(true, "message")
        #expect(AgentAccessRules(defaults: defaults).hiddenModeIDs.isEmpty)
    }

    @Test func theServerIsInTheApp() {
        #expect(FileManager.default.isExecutableFile(atPath: AgentSetup().server.path))
    }

    @Test func theGuideOpensInTheLanguageOfTheApp() {
        #expect(AgentSetup.guide(language: "de")?.absoluteString == "https://voxxloop.de/mcp")
        #expect(AgentSetup.guide(language: "en")?.absoluteString == "https://voxxloop.com/mcp")
    }

    @Test func theCommandQuotesAPathWithASpace() {
        var setup = AgentSetup(server: URL(filePath: "/Applications/voxxloop.app/Contents/Helpers/voxxloop-mcp"))
        #expect(
            setup.claudeCodeCommand
                == "claude mcp add --scope user voxxloop -- /Applications/voxxloop.app/Contents/Helpers/voxxloop-mcp")
        setup.server = URL(filePath: "/My Apps/voxxloop-mcp")
        #expect(setup.claudeCodeCommand.hasSuffix("-- '/My Apps/voxxloop-mcp'"))
        #expect(setup.configuration.contains(#""command" : "/My Apps/voxxloop-mcp""#))
    }
}
