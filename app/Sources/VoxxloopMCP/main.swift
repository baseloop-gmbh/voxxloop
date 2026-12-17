import Foundation

// The MCP server that ships in voxxloop.app (Contents/Helpers). An agent's app starts it
// and talks to it over stdin and stdout. It works while voxxloop is not running, reads
// the history from disk for every call and never writes.

let suite = "de.baseloop.voxxloop"
let tools = HistoryTools(
    // Without the old file: only the app moves that into the log.
    read: { HistoryLog(url: HistoryLog.standard.url, legacyURL: nil).read() },
    rules: {
        CFPreferencesAppSynchronize(suite as CFString)
        return AgentAccessRules(defaults: UserDefaults(suiteName: suite) ?? .standard)
    })
let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
var server = MCPServer(tools: tools, appVersion: version ?? "unknown")

while let line = readLine() {
    guard !line.allSatisfy(\.isWhitespace) else { continue }
    guard var answer = server.answer(to: Data(line.utf8)) else { continue }
    answer.append(UInt8(ascii: "\n"))
    FileHandle.standardOutput.write(answer)
}
