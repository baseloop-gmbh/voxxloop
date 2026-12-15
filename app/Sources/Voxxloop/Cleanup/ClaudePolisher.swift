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
    private let session: URLSession

    init(keyStore: any APIKeyStore, settings: CleanupSettings, session: URLSession = .shared) {
        self.keyStore = keyStore
        self.settings = settings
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

    func polish(_ polishRequest: PolishRequest) async throws -> PolishResult {
        guard let key = keyStore.read() else { throw PolisherError.noAPIKey }
        let model = await MainActor.run {
            Self.model(
                for: polishRequest, cleanupModel: settings.effectiveModel,
                writingModel: settings.effectiveWritingModel)
        }
        let request = try Self.request(
            key: key,
            model: model,
            system: CleanupPrompt.system(for: polishRequest),
            user: CleanupPrompt.user(for: polishRequest),
            effort: polishRequest.isWriting ? "medium" : "low",
            structured: polishRequest.isWriting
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
            result = PolishResult(text: CleanupPrompt.clean(text))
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
    /// Returns `nil` if it worked, otherwise a sentence for the user.
    func check() async -> String? {
        do {
            _ = try await polish(PolishRequest(transcript: "um so this is a test", mode: .standard))
            return nil
        } catch {
            return (error as? PolisherError)?.errorDescription ?? PolisherError.unusableResponse.errorDescription
        }
    }

    // MARK: Request

    /// Cleanup uses the cleanup model. Writing uses the mode's writing model, or the
    /// writing model from the settings.
    static func model(for request: PolishRequest, cleanupModel: String, writingModel: String) -> String {
        guard request.isWriting else { return cleanupModel }
        let own = request.mode.writingModel.trimmingCharacters(in: .whitespacesAndNewlines)
        return own.isEmpty ? writingModel : own
    }

    private struct Body: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        struct OutputConfig: Encodable {
            let effort: String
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
        let outputConfig: OutputConfig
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
    static func request(
        key: String, model: String, system: String, user: String, effort: String = "low", structured: Bool = false
    ) throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")

        let body = Body(
            model: model,
            // A 10-minute dictation is a few thousand tokens; the cleaned text is no longer.
            maxTokens: 8_192,
            stream: true,
            system: system,
            messages: [.init(role: "user", content: user)],
            outputConfig: .init(effort: effort, format: structured ? WrittenResult.format : nil),
            thinking: thinkingType(for: model).map { .init(type: $0) }
        )
        request.httpBody = try JSONEncoder().encode(body)
        return request
    }

    /// Thinking delays the first token and adds nothing to cleanup. Haiku accepts
    /// switching it off at low and medium effort; other models may not, so they get the
    /// default.
    static func thinkingType(for model: String) -> String? {
        model.hasPrefix("claude-haiku") ? "disabled" : nil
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
