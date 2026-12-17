import Foundation

/// How another app is told to start the server that ships in voxxloop.
struct AgentSetup {
    /// The server in the app bundle.
    var server = Bundle.main.bundleURL.appending(path: "Contents/Helpers/voxxloop-mcp")

    /// For a terminal; makes the history available to Claude Code in every project.
    var claudeCodeCommand: String {
        let path = server.path
        let quoted =
            path.contains(where: { !$0.isLetter && !$0.isNumber && !"/._-".contains($0) })
            ? "'\(path.replacingOccurrences(of: "'", with: "'\\''"))'" : path
        return "claude mcp add --scope user voxxloop -- \(quoted)"
    }

    /// The entry most other apps take in their configuration file, such as Claude Desktop.
    var configuration: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let value: JSONValue = ["mcpServers": ["voxxloop": ["command": .string(server.path), "args": []]]]
        return (try? encoder.encode(value)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }
}
