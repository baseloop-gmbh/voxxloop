import Foundation
import WhisperKit

/// Transcribes with WhisperKit. The model is downloaded once into Application Support
/// and stays loaded between dictations.
actor WhisperKitTranscriber: Transcriber {
    /// Multilingual large-v3 turbo, recommended by WhisperKit for macOS. A model picker
    /// follows in M6; until then this is the only place the model is named.
    static let defaultModel = "large-v3-v20240930_turbo"
    static let defaultModelDisplayName = "Whisper large-v3 turbo"

    /// Written into a model folder once its download has completed.
    private static let completeMarker = ".voxxloop-download-complete"

    private let model: String
    private let storageDirectory: URL
    private var whisperKit: WhisperKit?

    init(model: String = WhisperKitTranscriber.defaultModel, storageDirectory: URL) {
        self.model = model
        self.storageDirectory = storageDirectory
    }

    func prepare(onStatus: @escaping @Sendable (TranscriberStatus) -> Void) async throws {
        guard whisperKit == nil else {
            onStatus(.ready)
            return
        }

        let folder: URL
        if let existing = completedModelFolder() {
            folder = existing
        } else {
            folder = try await download(onStatus: onStatus)
        }

        onStatus(.loading)
        let start = ContinuousClock.now
        do {
            let config = WhisperKitConfig(
                modelFolder: folder.path,
                // Without this, WhisperKit puts the tokenizer into ~/Documents.
                tokenizerFolder: storageDirectory,
                verbose: false,
                logLevel: .error,
                prewarm: true,
                load: true,
                download: false
            )
            whisperKit = try await WhisperKit(config)
        } catch {
            Log.transcription.error("Model load failed: \(error.localizedDescription, privacy: .public)")
            throw TranscriberError.loadFailed
        }
        Log.timing("model load", since: start, logger: Log.transcription)
        onStatus(.ready)
    }

    func transcribe(_ audio: [Float], language: Language?, hints: [String]) async throws -> String {
        guard let whisperKit else { throw TranscriberError.notLoaded }

        var options = DecodingOptions(
            task: .transcribe,
            language: language?.rawValue,
            usePrefillPrompt: true,
            detectLanguage: language == nil,
            skipSpecialTokens: true,
            withoutTimestamps: true,
            chunkingStrategy: .vad
        )
        options.promptTokens = Self.promptTokens(for: hints, tokenizer: whisperKit.tokenizer)

        let signpostID = Log.signposter.makeSignpostID()
        let interval = Log.signposter.beginInterval("transcribe", id: signpostID)
        let start = ContinuousClock.now
        defer {
            Log.signposter.endInterval("transcribe", interval)
            Log.timing("transcription", since: start, logger: Log.transcription)
        }

        do {
            let results = try await whisperKit.transcribe(audioArray: audio, decodeOptions: options)
            return results.map(\.text).joined(separator: " ")
        } catch {
            Log.transcription.error("Transcription failed: \(error.localizedDescription, privacy: .public)")
            throw TranscriberError.transcriptionFailed
        }
    }

    private func download(onStatus: @escaping @Sendable (TranscriberStatus) -> Void) async throws -> URL {
        onStatus(.downloading(0))
        let start = ContinuousClock.now
        do {
            try FileManager.default.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
            let folder = try await WhisperKit.download(
                variant: model,
                downloadBase: storageDirectory,
                progressCallback: { progress in
                    onStatus(.downloading(progress.fractionCompleted))
                }
            )
            try Data().write(to: folder.appending(path: Self.completeMarker))
            Log.timing("model download", since: start, logger: Log.transcription)
            return folder
        } catch {
            Log.transcription.error("Model download failed: \(error.localizedDescription, privacy: .public)")
            throw TranscriberError.downloadFailed
        }
    }

    /// The folder of a fully downloaded copy of `model`, if there is one.
    /// The hints as a conditioning prompt, encoded the way WhisperKit's own CLI does:
    /// a leading space, special tokens removed. The decoder keeps only the last part of
    /// a long prompt.
    private static func promptTokens(for hints: [String], tokenizer: (any WhisperTokenizer)?) -> [Int]? {
        guard !hints.isEmpty, let tokenizer else { return nil }
        let tokens = tokenizer.encode(text: " " + hints.joined(separator: ", "))
            .filter { $0 < tokenizer.specialTokens.specialTokenBegin }
        return tokens.isEmpty ? nil : tokens
    }

    private func completedModelFolder() -> URL? {
        let fileManager = FileManager.default
        guard
            let enumerator = fileManager.enumerator(
                at: storageDirectory,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsPackageDescendants]
            )
        else { return nil }

        for case let url as URL in enumerator where url.lastPathComponent.hasSuffix("-\(model)") {
            if fileManager.fileExists(atPath: url.appending(path: Self.completeMarker).path) {
                return url
            }
        }
        return nil
    }
}
