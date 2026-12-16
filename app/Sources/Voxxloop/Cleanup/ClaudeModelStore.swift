import Foundation
import Observation

/// The Claude models the user can choose from: loaded from the API with the user's key and
/// kept for the next launch. Nothing is loaded without a key or while "local only" is on.
@MainActor
@Observable
final class ClaudeModelStore {
    /// Sends the request; replaced in tests.
    typealias Fetch = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    private static let modelsKey = "claudeModels"

    /// Newest first; empty until the list was loaded once.
    private(set) var models: [ClaudeModel] {
        didSet { defaults.set(try? JSONEncoder().encode(models), forKey: Self.modelsKey) }
    }
    /// Whether the last attempt to load the list failed.
    private(set) var hasFailed = false

    /// Models the API did not find since the list was loaded, so that not every dictation
    /// asks for them again.
    @ObservationIgnored private var missing: Set<String> = []
    @ObservationIgnored private var isLoaded = false
    @ObservationIgnored private let keyStore: any APIKeyStore
    @ObservationIgnored private let settings: CleanupSettings
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let fetch: Fetch

    init(
        keyStore: any APIKeyStore, settings: CleanupSettings, defaults: UserDefaults = .standard,
        fetch: @escaping Fetch = { try await URLSession.shared.data(for: $0) }
    ) {
        self.keyStore = keyStore
        self.settings = settings
        self.defaults = defaults
        self.fetch = fetch
        models =
            defaults.data(forKey: Self.modelsKey)
            .flatMap { try? JSONDecoder().decode([ClaudeModel].self, from: $0) } ?? []
    }

    /// The listed model with this ID. The list has some models under their dated ID, which
    /// can also be written without the date.
    func model(id: String) -> ClaudeModel? {
        models.first { $0.id == id }
            ?? models.first { model in
                guard model.id.hasPrefix(id + "-") else { return false }
                let date = model.id.dropFirst(id.count + 1)
                return date.count == 8 && date.allSatisfy(\.isNumber)
            }
    }

    /// The models to offer: the listed ones without those being retired. The default and the
    /// chosen one are always there, because the list may not be loaded, an ID can be typed,
    /// and a chosen model can be retired later.
    /// - Parameter forCleanup: Offer only models that can answer without thinking first. The
    ///   user waits for a dictation, and the others may take longer than cleanup may.
    func choices(chosen: String, forCleanup: Bool) -> [ClaudeModel] {
        var choices = models.filter { model in
            !model.isDeprecated && (!forCleanup || model.capabilities?.thinkingOff != nil)
        }
        for id in [CleanupSettings.defaultModel, chosen]
        where !id.isEmpty && !choices.contains(where: { $0.id == id }) {
            let listed = model(id: id)
            choices.append(
                ClaudeModel(id: id, name: listed?.name ?? id, isDeprecated: listed?.isDeprecated ?? false))
        }
        return choices
    }

    /// Loads the list, once per launch.
    func loadIfNeeded() async {
        guard !isLoaded else { return }
        await load()
    }

    func load() async {
        guard !settings.isLocalOnly, let key = keyStore.read() else { return }
        isLoaded = true
        do {
            let (data, response) = try await fetch(Self.request(key: key))
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200 else {
                Log.cleanup.error("Model list failed with HTTP \(status, privacy: .public)")
                throw ClaudePolisher.error(forStatus: status)
            }
            models = try JSONDecoder().decode(ClaudeModelPage.self, from: data).models
            missing = []
            hasFailed = false
            Log.cleanup.info("Model list loaded: \(self.models.count, privacy: .public)")
        } catch {
            // Tried again the next time a page with a choice of models opens.
            isLoaded = false
            hasFailed = !(error is CancellationError) && (error as? URLError)?.code != .cancelled
        }
    }

    /// The key was removed: another key may have other models.
    func clear() {
        models = []
        missing = []
        isLoaded = false
        hasFailed = false
    }

    func isMissing(_ id: String) -> Bool { missing.contains(id) }
    func markMissing(_ id: String) { missing.insert(id) }

    /// One page holds up to 1,000 models, so there is never a second one.
    static func request(key: String) throws -> URLRequest {
        guard let url = URL(string: "https://api.anthropic.com/v1/models?limit=1000") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue(ClaudePolisher.apiVersion, forHTTPHeaderField: "anthropic-version")
        return request
    }
}
