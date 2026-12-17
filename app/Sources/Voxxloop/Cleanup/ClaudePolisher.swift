import Foundation

/// Cleans up transcripts with the Anthropic Messages API, streamed over plain
/// `URLSession` (no SDK dependency, SPEC section 3).
final class ClaudePolisher: Polisher {
    static let apiVersion = "2026-10-21"
    static let endpoint: URL = {
        guard let url = URL(string: "https://api.anthropic.com/v1/messages") else {
            preconditionFailure("Invalid Messages API URL")
        }
        return url
    }()

    let keyStore: any APIKeyStore
    let settings: CleanupSettings
    /// What the listed models accept; without it a model is asked in the way every current
    /// one accepts.
    let models: ClaudeModelStore?
    private let session: URLSession

    init(
        keyStore: any APIKeyStore, settings: CleanupSettings, models: ClaudeModelStore? = nil,
        session: URLSession = .shared
    ) {
        self.keyStore = keyStore
        self.settings = settings
        self.models = models
        self.session = session
    }

    @MainActor var availability: PolisherAvailability {
        guard settings.isEnabled else { return .disabled }
        return keyStore.read() == nil ? .noAPIKey : .ready
    }

    /// Claude cleans up and writes in every mode.
    @MainActor func availability(in mode: Mode, writing: Bool) -> PolisherAvailability {
        availability
    }

    @MainActor func usesContext(in mode: Mode) -> Bool { true }

    /// Nothing to load: the model is on the other end of the request.
    func prepare(for mode: Mode) async {}

    /// Uses the model chosen for the mode. If the API does not find it, the default model
    /// takes its place and the result says so.
    func polish(_ request: PolishRequest) async throws -> PolishResult {
        let model = await model(for: request)
        guard model != CleanupSettings.defaultModel else { return try await polish(request, with: model) }
        if await models?.isMissing(model) != true {
            do {
                return try await polish(request, with: model)
            } catch PolisherError.modelNotFound {
                Log.cleanup.error("The chosen model was not found, using the default")
            }
        }
        var result = try await polish(request, with: CleanupSettings.defaultModel)
        await models?.markMissing(model)
        result.missingModel = model
        return result
    }

    @MainActor private func model(for request: PolishRequest) -> String {
        Self.model(
            for: request, cleanupModel: settings.effectiveModel, writingModel: settings.effectiveWritingModel)
    }

    private func polish(_ polishRequest: PolishRequest, with model: String) async throws -> PolishResult {
        guard let key = keyStore.read() else { throw PolisherError.noAPIKey }
        let capabilities = await models?.model(id: model)?.capabilities
        let request = try Self.request(
            key: key,
            model: model,
            system: CleanupPrompt.system(for: polishRequest),
            user: CleanupPrompt.user(for: polishRequest),
            effort: polishRequest.isWriting ? "medium" : "low",
            structured: polishRequest.isWriting,
            capabilities: capabilities,
            avoidsThinking: !polishRequest.isWriting
        )

        let text = try await complete(request)
        var result: PolishResult
        if polishRequest.isWriting {
            guard let written = WrittenResult.decode(text) else {
                Log.cleanup.error("Written result was not the expected JSON")
                throw PolisherError.unusableResponse
            }
            result = written
        } else {
            result = PolishResult(
                text: IntroductionLine.removed(
                    from: CleanupPrompt.clean(text), sources: [polishRequest.transcript]))
        }
        guard !result.text.isEmpty else { throw PolisherError.unusableResponse }
        result.model = model
        return result
    }

    /// Sends a request and returns the text of the finished reply. Throws for an HTTP or
    /// stream error, a refusal and a reply cut off at the token limit.
    /// - Parameter timing: The names the two timings are logged under.
    func complete(
        _ request: URLRequest,
        timing: (firstToken: StaticString, complete: StaticString) = ("cleanup first token", "cleanup complete")
    ) async throws -> String {
        let start = ContinuousClock.now
        let (bytes, response): (URLSession.AsyncBytes, URLResponse)
        do {
            (bytes, response) = try await session.bytes(for: request)
        } catch {
            throw Self.map(error)
        }
        guard let http = response as? HTTPURLResponse else { throw PolisherError.unusableResponse }
        guard http.statusCode == 200 else {
            Log.cleanup.error("Cleanup request failed with HTTP \(http.statusCode, privacy: .public)")
            throw Self.error(forStatus: http.statusCode)
        }

        var parser = MessageStreamParser()
        do {
            for try await line in bytes.lines {
                let hadText = parser.hasText
                parser.consume(line: line)
                if !hadText, parser.hasText {
                    Log.timing(timing.firstToken, since: start, logger: Log.cleanup)
                }
                if parser.isFinished { break }
            }
        } catch {
            throw Self.map(error)
        }
        Log.timing(timing.complete, since: start, logger: Log.cleanup)

        if let errorType = parser.errorType {
            Log.cleanup.error("Cleanup stream error: \(errorType, privacy: .public)")
            throw errorType == "overloaded_error" ? PolisherError.overloaded : PolisherError.unusableResponse
        }
        // A refusal or a reply cut off at the token limit is not usable text.
        guard parser.stopReason == "end_turn" || parser.stopReason == "stop_sequence" else {
            Log.cleanup.error("Cleanup stopped: \(parser.stopReason ?? "unknown", privacy: .public)")
            throw PolisherError.unusableResponse
        }
        return parser.text
    }

    /// Sends a short sample to check the key and the model, for the Settings window.
    /// Returns `nil` if it worked, otherwise a sentence for the user. No other model takes
    /// the place of one that is not found.
    func check() async -> String? {
        do {
            let request = PolishRequest(transcript: "um so this is a test", mode: .standard)
            _ = try await polish(request, with: model(for: request))
            return nil
        } catch {
            return (error as? PolisherError)?.errorDescription ?? PolisherError.unusableResponse.errorDescription
        }
    }

    // MARK: Request

    /// The mode's own model for cleanup or for writing, or the one from the settings.
    static func model(for request: PolishRequest, cleanupModel: String, writingModel: String) -> String {
        let own = request.isWriting ? request.mode.writingModel : request.mode.cleanupModel
        let trimmed = own.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty else { return trimmed }
        return request.isWriting ? writingModel : cleanupModel
    }

    private struct Body: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        struct OutputConfig: Encodable {
            let effort: String?
            /// Structured output, for writing from context.
            let format: WrittenResult.Format?
        }

        struct Thinking: Encodable {
            let type: String
        }

        let model: String
        let maxTokens: Int
        let stream: Bool
        let system: String
        let messages: [Message]
        let outputConfig: OutputConfig?
        let thinking: Thinking?

        enum CodingKeys: String, CodingKey {
            case model, stream, system, messages, thinking
            case maxTokens = "max_tokens"
            case outputConfig = "output_config"
        }
    }

    /// - Parameter effort: `low` for cleanup, where the user is waiting; `medium` for
    ///   writing a reply from context, where the result is worth a little more time.
    /// - Parameter structured: Ask for a `WrittenResult` JSON object instead of plain text.
    /// - Parameter capabilities: What the model accepts, if it is known; a request with a
    ///   setting the model does not have fails.
    /// - Parameter avoidsThinking: Switch thinking off wherever the model allows it.
    static func request(
        key: String, model: String, system: String, user: String, effort: String = "low", structured: Bool = false,
        capabilities: ClaudeModel.Capabilities? = nil, avoidsThinking: Bool = false
    ) throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")

        let accepted = capabilities.map { $0.efforts.contains(effort) } ?? true
        let format = structured ? WrittenResult.format : nil
        let body = Body(
            model: model,
            // A 10-minute dictation is a few thousand tokens; the cleaned text is no longer.
            maxTokens: 8_192,
            stream: true,
            system: system,
            messages: [.init(role: "user", content: user)],
            outputConfig: accepted || structured ? .init(effort: accepted ? effort : nil, format: format) : nil,
            thinking: thinkingType(for: model, capabilities: avoidsThinking ? capabilities : nil)
                .map { .init(type: $0) }
        )
        request.httpBody = try JSONEncoder().encode(body)
        return request
    }

    /// Thinking delays the first token and adds nothing to cleanup. The list of models says
    /// how to switch it off. Without that, only Haiku is known to accept it, at low and
    /// medium effort, and other models get their default.
    static func thinkingType(for model: String, capabilities: ClaudeModel.Capabilities? = nil) -> String? {
        if let capabilities { return capabilities.thinkingOff }
        return model.hasPrefix("claude-haiku") ? "disabled" : nil
    }

    // MARK: Errors

    static func error(forStatus status: Int) -> PolisherError {
        switch status {
        case 401, 403: .invalidAPIKey
        case 404: .modelNotFound
        case 429: .rateLimited
        case 500...599: .overloaded
        default: .unusableResponse
        }
    }

    private static func map(_ error: any Error) -> PolisherError {
        if error is CancellationError { return .timedOut }
        if let urlError = error as? URLError {
            return urlError.code == .cancelled || urlError.code == .timedOut ? .timedOut : .network
        }
        return .unusableResponse
    }
}
