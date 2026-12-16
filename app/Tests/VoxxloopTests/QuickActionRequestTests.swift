import Foundation
import Testing

@testable import Voxxloop

/// What a quick action and the correction of a dictation send to the Messages API, against a stub, and the pieces that
/// feed it: the selection's whitespace and a mode's output language.
@MainActor
@Suite(.serialized)
struct QuickActionRequestTests {
    private func makeRewriter(writingModel: String = "writing-model") -> ClaudePolisher {
        let defaults = UserDefaults(suiteName: "QuickActionRequestTests") ?? .standard
        defaults.removePersistentDomain(forName: "QuickActionRequestTests")
        let settings = CleanupSettings(defaults: defaults)
        settings.writingModel = writingModel
        return ClaudePolisher(
            keyStore: FakeAPIKeyStore(key: "sk-ant-test-1234"), settings: settings, session: StubURLProtocol.session())
    }

    nonisolated private static func streaming(_ text: String, stopReason: String = "end_turn") -> StubURLProtocol.Reply
    {
        let body = """
            event: content_block_delta
            data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"\(text)"}}

            event: message_delta
            data: {"type":"message_delta","delta":{"stop_reason":"\(stopReason)"}}

            event: message_stop
            data: {"type":"message_stop"}

            """
        return .init(status: 200, body: Data(body.utf8))
    }

    @Test func anActionSendsItsPromptWithTheWritingModel() async throws {
        StubURLProtocol.respond = { _ in Self.streaming("The text.") }
        let request = RewriteRequest(action: .fixSpelling, text: "Teh text.")

        let result = try await makeRewriter().rewrite(request)

        #expect(result == "The text.")
        let body = try #require(StubURLProtocol.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["model"] as? String == "writing-model")
        #expect(json["stream"] as? Bool == true)
        #expect(json["system"] as? String == QuickActionPrompt.system(for: request))
        let messages = try #require(json["messages"] as? [[String: Any]])
        #expect(messages.first?["content"] as? String == "<selected_text>\nTeh text.\n</selected_text>")
        // Plain text, not the structured result of writing from context.
        #expect((json["output_config"] as? [String: Any])?["format"] == nil)
    }

    @Test func anActionCanNameItsOwnModel() {
        var action = QuickAction.translate
        #expect(ClaudePolisher.model(for: action, writingModel: "writing-model") == "writing-model")
        action.model = "  own-model "
        #expect(ClaudePolisher.model(for: action, writingModel: "writing-model") == "own-model")
    }

    @Test(arguments: [("", "writing-model"), (" own-model ", "own-model")])
    func aCorrectionUsesTheModelForRepliesAndRewrites(_ own: String, _ expected: String) async throws {
        StubURLProtocol.respond = { _ in Self.streaming("See you on Tuesday.") }
        var mode = Mode.standard
        mode.writingModel = own
        let request = CorrectionRequest(
            text: "See you on Monday.", transcript: "see you on monday", correction: "Tuesday", mode: mode)

        let result = try await makeRewriter().correct(request)

        #expect(result == PolishResult(text: "See you on Tuesday.", model: expected))
        let body = try #require(StubURLProtocol.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["model"] as? String == expected)
        #expect(json["system"] as? String == CorrectionPrompt.system(for: request))
        let messages = try #require(json["messages"] as? [[String: Any]])
        #expect(messages.first?["content"] as? String == CorrectionPrompt.user(for: request))
    }

    @Test func aReplyCutOffAtTheTokenLimitIsNotUsed() async {
        StubURLProtocol.respond = { _ in Self.streaming("Half a", stopReason: "max_tokens") }
        await #expect(throws: PolisherError.unusableResponse) {
            try await makeRewriter().rewrite(RewriteRequest(action: .translate, text: "Long text"))
        }
    }

    @Test func anHTTPErrorIsMapped() async {
        StubURLProtocol.respond = { _ in .init(status: 401) }
        await #expect(throws: PolisherError.invalidAPIKey) {
            try await makeRewriter().rewrite(RewriteRequest(action: .translate, text: "Text"))
        }
    }

    // MARK: Selection whitespace

    @Test func theWhitespaceAroundASelectionIsRemembered() {
        let context = CapturedContext.make(selection: "\t A paragraph.\n\n", clipboard: nil)
        #expect(context.selection == "A paragraph.")
        #expect(context.selectionLeading == "\t ")
        #expect(context.selectionTrailing == "\n\n")
    }

    @Test func aSelectionWithoutWhitespaceHasNoneToPutBack() {
        let context = CapturedContext.make(selection: "Word", clipboard: "Other")
        #expect(context.selectionLeading.isEmpty)
        #expect(context.selectionTrailing.isEmpty)
        #expect(CapturedContext.make(selection: "  ", clipboard: nil).selectionLeading.isEmpty)
    }

    // MARK: Output language of a mode

    @Test func aModeWritesInTheLanguageThatWasSpokenByDefault() throws {
        #expect(Mode.email.outputLanguageCode == nil)
        #expect(!CleanupPrompt.system(mode: .email, vocabulary: []).contains("Language: output"))

        // Saved before the setting existed.
        let old = Data(#"{"id":"x","name":"X"}"#.utf8)
        #expect(try JSONDecoder().decode(Mode.self, from: old).outputLanguage == Mode.sameAsInput)
    }

    @Test func anOutputLanguageIsAddedToTheCleanupPrompt() {
        var mode = Mode.email
        mode.outputLanguage = "en"
        let system = CleanupPrompt.system(mode: mode, vocabulary: [])
        #expect(system.contains("Language: output the cleaned text in English."))
        #expect(system.contains("translate it faithfully"))
    }

    @Test func whenWritingTheInstructionCanStillNameAnotherLanguage() {
        var mode = Mode.email
        mode.outputLanguage = "de"
        let system = CleanupPrompt.system(mode: mode, vocabulary: [], fromInstruction: true)
        #expect(system.contains("Language: write the result in German, unless the transcript asks for another"))
    }

    @Test func theOutputLanguageSurvivesSaving() throws {
        var mode = Mode.message
        mode.outputLanguage = "fr"
        let decoded = try JSONDecoder().decode(Mode.self, from: JSONEncoder().encode(mode))
        #expect(decoded.outputLanguageCode == "fr")
    }
}
