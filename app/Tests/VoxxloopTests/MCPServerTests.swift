import Foundation
import Testing

@testable import Voxxloop

struct MCPServerTests {
    private static let meta: JSONValue = [
        "io.modelcontextprotocol/protocolVersion": "2026-07-28", "io.modelcontextprotocol/clientCapabilities": [:],
    ]

    private func makeServer(isEnabled: Bool = true) -> MCPServer {
        let entry = HistoryEntry(text: "Line one\nline two", date: .now)
        return MCPServer(
            tools: HistoryTools(read: { [entry] }, rules: { AgentAccessRules(isEnabled: isEnabled) }),
            appVersion: "1.2.3")
    }

    private func send(_ message: JSONValue, to server: inout MCPServer) throws -> JSONValue {
        let line = server.answer(to: message.data)
        let answer = try #require(line)
        #expect(!answer.contains(UInt8(ascii: "\n")))
        return try JSONDecoder().decode(JSONValue.self, from: answer)
    }

    private func request(_ method: String, _ params: JSONValue = [:]) -> JSONValue {
        ["jsonrpc": "2.0", "id": 7, "method": .string(method), "params": params]
    }

    private func current(_ method: String, _ params: [String: JSONValue] = [:]) -> JSONValue {
        request(method, .object(params.merging(["_meta": Self.meta]) { $1 }))
    }

    // MARK: The current revision

    @Test func aClientOfTheCurrentRevisionNeedsNoHandshake() throws {
        var server = makeServer()
        let found = try send(current("server/discover"), to: &server)
        #expect(found["id"] == 7)
        #expect(found["result"]?["supportedVersions"] == ["2026-07-28"])
        #expect(found["result"]?["resultType"] == "complete")
        #expect(found["result"]?["cacheScope"] == "public")
        #expect(
            found["result"]?["_meta"]?["io.modelcontextprotocol/serverInfo"]?["version"] == "1.2.3")

        let list = try send(current("tools/list"), to: &server)
        guard case .array(let tools) = list["result"]?["tools"] else {
            Issue.record("No tools")
            return
        }
        #expect(tools.compactMap { $0["name"]?.string } == HistoryTools.Tool.allCases.map(\.rawValue))
        #expect(tools.allSatisfy { $0["annotations"]?["readOnlyHint"] == true })
    }

    @Test func anotherVersionIsRefusedWithTheSupportedOne() throws {
        var server = makeServer()
        let answer = try send(
            request("tools/list", ["_meta": ["io.modelcontextprotocol/protocolVersion": "1900-01-01"]]), to: &server)
        #expect(answer["error"]?["code"] == -32022)
        #expect(answer["error"]?["data"] == ["supported": ["2026-07-28"], "requested": "1900-01-01"])
    }

    @Test func aRequestWithoutVersionOrHandshakeIsRefused() throws {
        var server = makeServer()
        #expect(try send(request("tools/list"), to: &server)["error"]?["code"] == -32602)
    }

    // MARK: Earlier revisions

    @Test(arguments: [("2025-06-18", "2025-06-18"), ("2025-03-26", "2025-11-25"), ("2099-01-01", "2025-11-25")])
    func theHandshakeSettlesTheVersion(_ requested: String, _ expected: String) throws {
        var server = makeServer()
        let answer = try send(
            request("initialize", ["protocolVersion": .string(requested), "capabilities": [:]]), to: &server)
        #expect(answer["result"]?["protocolVersion"]?.string == expected)
        let notified = server.answer(to: Data(#"{"jsonrpc":"2.0","method":"notifications/initialized"}"#.utf8))
        #expect(notified == nil)
        #expect(try send(request("ping"), to: &server)["result"] == [:])
        #expect(try send(request("tools/list"), to: &server)["result"]?["tools"] != nil)
    }

    // MARK: Calls

    @Test func aToolAnswersWithJSONAsText() throws {
        var server = makeServer()
        let answer = try send(current("tools/call", ["name": "list_dictations"]), to: &server)
        guard case .array(let content) = answer["result"]?["content"], let text = content.first?["text"]?.string else {
            Issue.record("No content")
            return
        }
        #expect(answer["result"]?["isError"] == false)
        let result = try JSONDecoder().decode(JSONValue.self, from: Data(text.utf8))
        #expect(result["total"] == 1)
    }

    @Test func switchedOffIsAnErrorOfTheToolThatTheAgentCanRead() throws {
        var server = makeServer(isEnabled: false)
        let answer = try send(current("tools/call", ["name": "list_dictations"]), to: &server)
        #expect(answer["result"]?["isError"] == true)
        #expect(answer["result"]?.text.contains("Settings > History") == true)
    }

    @Test func whatDoesNotExistIsRefused() throws {
        var server = makeServer()
        #expect(try send(current("tools/call", ["name": "delete"]), to: &server)["error"]?["code"] == -32602)
        #expect(try send(current("prompts/get", ["name": "x"]), to: &server)["error"]?["code"] == -32602)
        #expect(try send(current("resources/list"), to: &server)["error"]?["code"] == -32601)
        let broken = server.answer(to: Data("{".utf8)) ?? Data()
        #expect(String(decoding: broken, as: UTF8.self).contains("-32700"))
    }

    @Test(arguments: HistoryPrompt.allCases)
    func aPromptNamesItsPeriod(_ prompt: HistoryPrompt) throws {
        var server = makeServer()
        let given = prompt == .dailyLog ? "2026-03-09" : "30"
        let answer = try send(
            current("prompts/get", ["name": .string(prompt.rawValue), "arguments": [prompt.argument: .string(given)]]),
            to: &server)
        #expect(answer["result"]?["messages"]?.text.contains(given) == true)
        #expect(prompt.text(argument: nil).contains(prompt == .dailyLog ? "today" : "last 7 days"))
    }
}
