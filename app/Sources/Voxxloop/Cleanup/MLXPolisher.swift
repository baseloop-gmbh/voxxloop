import Foundation
import MLX
import MLXLLM
import MLXLMCommon

/// Cleans up with the cleanup model on this Mac, run with MLX (SPEC section 5, Cleanup
/// on this Mac). The model is loaded when a recording starts, stays in memory between
/// dictations and is let go after a while without one, or when memory gets short.
actor MLXPolisher: Polisher {
    /// How long the model stays in memory without a dictation.
    static let idleLimit: Duration = .seconds(15 * 60)

    private let store: CleanupModelStore?
    private let fixedDirectory: URL?
    private let idleLimit: Duration
    private var container: ModelContainer?
    private var loading: Task<ModelContainer, any Error>?
    private var idleTask: Task<Void, Never>?
    private var memoryPressure: (any DispatchSourceMemoryPressure)?

    init(store: CleanupModelStore, idleLimit: Duration = MLXPolisher.idleLimit) {
        self.store = store
        self.fixedDirectory = nil
        self.idleLimit = idleLimit
    }

    /// With a model folder of its own, for the evaluation (`make eval-cleanup`).
    init(modelDirectory: URL) {
        self.store = nil
        self.fixedDirectory = modelDirectory
        self.idleLimit = Self.idleLimit
    }

    @MainActor func availability(in mode: Mode, writing: Bool) -> PolisherAvailability {
        guard !writing else { return .needsAPIBackend }
        guard let store else { return .ready }
        switch store.state {
        case .ready: return .ready
        case .downloading(let progress): return .downloading(progress)
        case .notDownloaded, .failed: return .modelNotDownloaded
        }
    }

    @MainActor func usesContext(in mode: Mode) -> Bool { false }

    func prepare(for mode: Mode) async {
        _ = try? await loaded()
    }

    func polish(_ request: PolishRequest) async throws -> PolishResult {
        let user = SmallModelCleanupPrompt.user(transcript: request.transcript)
        let prompt = QwenChatPrompt.render(system: SmallModelCleanupPrompt.system(for: request), user: user)
        // Greedy: the same dictation gives the same text.
        let output = try await generate(
            prompt: prompt, maxTokens: SmallModelCleanupPrompt.maxTokens(forUser: user), temperature: 0,
            timing: ("local cleanup first token", "local cleanup complete"))
        // Cut off at the limit: a dictation without its end must not pass as cleaned up.
        guard !output.reachedLimit else { throw PolisherError.unusableResponse }

        let text = IntroductionLine.removed(
            from: SmallModelCleanupPrompt.clean(output.text), sources: [request.transcript])
        guard !text.isEmpty else { throw PolisherError.unusableResponse }
        return PolishResult(text: text, model: await modelName())
    }

    /// Runs the model on a prompt that is already in its chat format, for cleanup and
    /// for quick actions.
    /// - Returns: The text, and whether it ends where the token limit cut it off.
    func generate(
        prompt: String, maxTokens: Int, temperature: Float, timing: (first: StaticString, complete: StaticString)
    ) async throws -> (text: String, reachedLimit: Bool) {
        let container = try await loaded()
        let start = ContinuousClock.now

        // The markers in the prompt are the model's own tokens, so none are added.
        let tokens = await container.tokenizer.encode(text: prompt, addSpecialTokens: false)
        let parameters = GenerateParameters(maxTokens: maxTokens, temperature: temperature)
        var output = ""
        var reachedLimit = false
        var isFirst = true
        do {
            let stream = try await container.generate(input: LMInput(tokens: MLXArray(tokens)), parameters: parameters)
            for await event in stream {
                switch event {
                case .chunk(let text):
                    if isFirst {
                        isFirst = false
                        Log.timing(timing.first, since: start, logger: Log.cleanup)
                    }
                    output += text
                case .info(let info):
                    if case .length = info.stopReason { reachedLimit = true }
                default:
                    continue
                }
            }
        } catch {
            Log.cleanup.error("Local model failed: \(String(describing: type(of: error)), privacy: .public)")
            throw PolisherError.unusableResponse
        }
        // Stopped by the time limit: what there is of the text is not the whole text.
        guard !Task.isCancelled else { throw PolisherError.timedOut }
        Log.timing(timing.complete, since: start, logger: Log.cleanup)
        scheduleUnload()
        return (output, reachedLimit)
    }

    /// The name of the model, as the history shows it.
    private func modelName() async -> String? {
        if let fixedDirectory { return fixedDirectory.lastPathComponent }
        return await store?.model?.name
    }

    /// The memory MLX holds for the model and its work, now and at most so far, in bytes.
    nonisolated static var memory: (active: Int, peak: Int) {
        (Memory.activeMemory, Memory.peakMemory)
    }

    /// Lets the model go. The next dictation loads it again.
    func unload() {
        guard container != nil else { return }
        container = nil
        idleTask?.cancel()
        idleTask = nil
        Memory.clearCache()
        Log.cleanup.info("Cleanup model unloaded")
    }

    // MARK: Loading

    /// The model, loaded if it is not. Callers that arrive while it loads wait for the
    /// same load. A caller that is cancelled, as by the time limit of a cleanup, leaves
    /// at once; the load goes on for the next dictation.
    private func loaded() async throws -> ModelContainer {
        if let container {
            scheduleUnload()
            return container
        }
        // Nothing is awaited between the look at `loading` and setting it, so two
        // callers never start two loads.
        let load = loading ?? startLoading()
        // A task's value does not come back early when the one waiting is cancelled; a
        // stream's does.
        let results = AsyncThrowingStream<ModelContainer, any Error> { continuation in
            Task {
                do {
                    continuation.yield(try await load.value)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
        for try await container in results {
            return container
        }
        throw CancellationError()
    }

    /// Starts the one load. It keeps the model when it is done, whoever still waits.
    private func startLoading() -> Task<ModelContainer, any Error> {
        let task = Task<ModelContainer, any Error> {
            defer { loading = nil }
            guard let directory = await modelDirectory() else { throw PolisherError.modelUnavailable }
            let start = ContinuousClock.now
            do {
                let container = try await LLMModelFactory.shared.loadContainer(
                    from: directory, using: CleanupTokenizerLoader())
                Log.timing("cleanup model load", since: start, logger: Log.cleanup)
                Log.cleanup.info("Cleanup model loaded: \(Memory.activeMemory / 1_048_576) MB")
                self.container = container
                observeMemoryPressure()
                scheduleUnload()
                return container
            } catch {
                Log.cleanup.error("Cleanup model load failed: \(error.localizedDescription, privacy: .public)")
                throw PolisherError.modelUnavailable
            }
        }
        loading = task
        return task
    }

    private func modelDirectory() async -> URL? {
        if let fixedDirectory { return fixedDirectory }
        return await store?.readyDirectory
    }

    private func scheduleUnload() {
        idleTask?.cancel()
        let limit = idleLimit
        idleTask = Task { [weak self] in
            try? await Task.sleep(for: limit)
            guard !Task.isCancelled else { return }
            await self?.unload()
        }
    }

    /// The model takes a few gigabytes; under memory pressure another app needs them more.
    private func observeMemoryPressure() {
        guard memoryPressure == nil else { return }
        let source = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .global())
        source.setEventHandler { [weak self] in
            Task { await self?.unload() }
        }
        source.resume()
        memoryPressure = source
    }
}
