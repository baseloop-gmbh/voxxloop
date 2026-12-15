import Foundation
import Testing

@testable import Voxxloop

/// The Messages API request and the handling of its responses, against a stub.
@MainActor
@Suite(.serialized)
struct ClaudePolisherTests {
    private func makePolisher(key: String? = "sk-ant-test-1234", model: String = "claude-haiku-5-5") -> ClaudePolisher {
        let defaults = UserDefaults(suiteName: "ClaudePolisherTests") ?? .standard
        defaults.removePersistentDomain(forName: "ClaudePolisherTests")
        let settings = CleanupSettings(defaults: defaults)
        settings.model = model
        return ClaudePolisher(
            keyStore: FakeAPIKeyStore(key: key), settings: settings, session: StubURLProtocol.session())
    }

    nonisolated private static func streaming(_ text: String, stopReason: String = "end_turn") -> StubURLProtocol.Reply
    {
        let escaped = text.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        let body = """
            event: content_block_delta
            data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"\(escaped)"}}

            event: message_delta
            data: {"type":"message_delta","delta":{"stop_reason":"\(stopReason)"}}

            event: message_stop
            data: {"type":"message_stop"}

            """
        return .init(status: 200, body: Data(body.utf8))
    }

    @Test func sendsAStreamingRequestWithTheKeyAndVersion() async throws {
        StubURLProtocol.respond = { _ in Self.streaming("Hello, world.") }
        let result = try await makePolisher().polish(PolishRequest(transcript: "um hello world", mode: .standard))

        // The result names the model that wrote it, for the history.
        #expect(result == PolishResult(text: "Hello, world.", model: "claude-haiku-5-5"))
        let request = try #require(StubURLProtocol.lastRequest)
        #expect(request.url == ClaudePolisher.endpoint)
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "x-api-key") == "sk-ant-test-1234")
        #expect(request.value(forHTTPHeaderField: "anthropic-version") == ClaudePolisher.apiVersion)

        let body = try #require(StubURLProtocol.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["model"] as? String == "claude-haiku-5-5")
        #expect(json["stream"] as? Bool == true)
        #expect((json["thinking"] as? [String: Any])?["type"] as? String == "disabled")
        #expect((json["output_config"] as? [String: Any])?["effort"] as? String == "low")
        // Rejected by current models, so never sent.
        #expect(json["temperature"] == nil)
        let messages = try #require(json["messages"] as? [[String: Any]])
        #expect(messages.count == 1)
        #expect(messages.first?["role"] as? String == "user")
        #expect((messages.first?["content"] as? String)?.contains("<transcript>") == true)
    }

    @Test func otherModelsKeepTheirThinkingDefault() async throws {
        StubURLProtocol.respond = { _ in Self.streaming("Hello.") }
        _ = try await makePolisher(model: "claude-sonnet-5-5").polish(
            PolishRequest(transcript: "hello", mode: .standard))
        let body = try #require(StubURLProtocol.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["thinking"] == nil)
    }

    @Test(arguments: [
        (401, PolisherError.invalidAPIKey),
        (404, .modelNotFound),
        (429, .rateLimited),
        (529, .overloaded),
        (400, .unusableResponse),
    ])
    func httpErrorsAreMapped(_ status: Int, _ expected: PolisherError) async {
        StubURLProtocol.respond = { _ in .init(status: status, body: Data(#"{"type":"error"}"#.utf8)) }
        await #expect(throws: expected) {
            try await makePolisher().polish(PolishRequest(transcript: "hello", mode: .standard))
        }
    }

    @Test(arguments: ["refusal", "max_tokens"])
    func incompleteRepliesAreNotUsed(_ stopReason: String) async {
        StubURLProtocol.respond = { _ in Self.streaming("Partial", stopReason: stopReason) }
        await #expect(throws: PolisherError.unusableResponse) {
            try await makePolisher().polish(PolishRequest(transcript: "hello", mode: .standard))
        }
    }

    @Test func noKeyMeansNoRequest() async {
        StubURLProtocol.lastRequest = nil
        let polisher = makePolisher(key: nil)
        #expect(polisher.availability == .noAPIKey)
        await #expect(throws: PolisherError.noAPIKey) {
            try await polisher.polish(PolishRequest(transcript: "hello", mode: .standard))
        }
        #expect(StubURLProtocol.lastRequest == nil)
    }

    @Test func emptyModelFallsBackToTheDefault() {
        let defaults = UserDefaults(suiteName: "ClaudePolisherTests.model") ?? .standard
        defaults.removePersistentDomain(forName: "ClaudePolisherTests.model")
        let settings = CleanupSettings(defaults: defaults)
        settings.model = "  "
        #expect(settings.effectiveModel == CleanupSettings.defaultModel)
    }

    @Test func keyIsMasked() {
        #expect(APIKeyMask.mask("sk-ant-api03-abcdefghijklmnop-WXYZ") == "sk-ant-…WXYZ")
        #expect(!APIKeyMask.mask("sk-ant-api03-abcdefghijklmnop-WXYZ").contains("abcdef"))
    }

    @Test func writingFromContextGetsMoreEffort() async throws {
        StubURLProtocol.respond = { _ in
            Self.streaming(#"{"action":"new_text","text":"Hi Anna, thanks, we are booked until March."}"#)
        }
        var mode = Mode.email
        mode.contextUse = .instruction
        let context = CapturedContext.make(selection: "Can you come on 3 March?", clipboard: nil)
        _ = try await makePolisher().polish(
            PolishRequest(transcript: "answer with a polite no", mode: mode, context: context))

        let body = try #require(StubURLProtocol.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        let outputConfig = try #require(json["output_config"] as? [String: Any])
        #expect(outputConfig["effort"] as? String == "medium")
        let format = try #require(outputConfig["format"] as? [String: Any])
        #expect(format["type"] as? String == "json_schema")
        let schema = try #require(format["schema"] as? [String: Any])
        #expect(schema["additionalProperties"] as? Bool == false)
        #expect(schema["required"] as? [String] == ["action", "text"])
        #expect((json["system"] as? String)?.contains("carry it out") == true)
        let content = (json["messages"] as? [[String: Any]])?.first?["content"] as? String
        #expect(content?.contains("<selected_text>\nCan you come on 3 March?\n</selected_text>") == true)
    }

    @Test(arguments: [
        (WrittenResult.newText, PolishResult.Kind.newText),
        (WrittenResult.replaceSelection, .replacement),
    ])
    func writtenResultsSayWhetherTheyReplaceTheSelection(_ action: String, _ kind: PolishResult.Kind) async throws {
        StubURLProtocol.respond = { _ in
            Self.streaming(#"{"action":"\#(action)","text":"Hi Anna, I will come."}"#)
        }
        var mode = Mode.email
        mode.contextUse = .instruction
        let context = CapturedContext.make(selection: "Will you come?", clipboard: nil)
        let result = try await makePolisher().polish(
            PolishRequest(transcript: "say I will come", mode: mode, context: context))
        #expect(result.text == "Hi Anna, I will come.")
        #expect(result.kind == kind)
    }

    @Test func plainCleanupAsksForNoJSON() async throws {
        StubURLProtocol.respond = { _ in Self.streaming("Hello.") }
        _ = try await makePolisher().polish(PolishRequest(transcript: "hello", mode: .standard))
        let body = try #require(StubURLProtocol.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect((json["output_config"] as? [String: Any])?["format"] == nil)
    }

    @Test func writtenTextThatIsNotJSONIsRejected() async {
        StubURLProtocol.respond = { _ in Self.streaming("The result is a summary: Thursday.") }
        var mode = Mode.email
        mode.contextUse = .instruction
        let context = CapturedContext.make(selection: "Can you come?", clipboard: nil)
        await #expect(throws: PolisherError.unusableResponse) {
            try await makePolisher().polish(PolishRequest(transcript: "shorten this", mode: mode, context: context))
        }
    }

    @Test func writingUsesTheWritingModelAndTheModesOwnFirst() {
        let context = CapturedContext.make(selection: "Can you come?", clipboard: nil)
        var mode = Mode.email
        mode.contextUse = .instruction
        let cleanup = PolishRequest(transcript: "hi", mode: mode)
        let reply = PolishRequest(transcript: "say yes", mode: mode, context: context)
        #expect(ClaudePolisher.model(for: cleanup, cleanupModel: "small", writingModel: "large") == "small")
        #expect(ClaudePolisher.model(for: reply, cleanupModel: "small", writingModel: "large") == "large")

        mode.writingModel = " own "
        let ownReply = PolishRequest(transcript: "say yes", mode: mode, context: context)
        #expect(ClaudePolisher.model(for: ownReply, cleanupModel: "small", writingModel: "large") == "own")
        let instruction = PolishRequest(transcript: "write Anna", mode: mode, fromInstruction: true)
        #expect(ClaudePolisher.model(for: instruction, cleanupModel: "small", writingModel: "large") == "own")
    }
}
