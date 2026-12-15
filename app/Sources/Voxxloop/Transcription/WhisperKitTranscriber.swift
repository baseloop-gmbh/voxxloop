import Foundation
import WhisperKit

/// Transcribes with WhisperKit. Models are downloaded once into Application Support,
/// and the chosen one stays loaded between dictations.
actor WhisperKitTranscriber: Transcriber {
    /// Written into a model folder once its download has completed.
    private static let completeMarker = ".voxxloop-download-complete"

    private let storageDirectory: URL
    private var whisperKit: WhisperKit?
    private var loadedModel: String?
    /// The model of the latest `prepare` call. An earlier call that finishes later
    /// does not replace it.
    private var requestedModel: String?

    init(storageDirectory: URL) {
        self.storageDirectory = storageDirectory
    }

    func prepare(model: String, onStatus: @escaping @Sendable (TranscriberStatus) -> Void) async throws {
        requestedModel = model
        if whisperKit != nil, loadedModel == model {
            onStatus(.ready)
            return
        }

        let folder: URL
        if let existing = Self.completedModelFolder(model: model, in: storageDirectory) {
            folder = existing
        } else {
            folder = try await download(model, onStatus: onStatus)
        }
        guard requestedModel == model else { return }

        // Only one model is kept in memory: the large one alone takes over a gigabyte.
        whisperKit = nil
        loadedModel = nil
        onStatus(.loading)
        let start = ContinuousClock.now
        let loaded: WhisperKit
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
            loaded = try await WhisperKit(config)
        } catch {
            Log.transcription.error("Model load failed: \(error.localizedDescription, privacy: .public)")
            throw TranscriberError.loadFailed
        }
        guard requestedModel == model else { return }
        whisperKit = loaded
        loadedModel = model
        Log.timing("model load", since: start, logger: Log.transcription)
        Log.transcription.info("Speech model \(model, privacy: .public) ready")
        onStatus(.ready)
    }

    func transcribe(_ audio: [Float], language: Language?, hints: [String]) async throws -> Transcription {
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
            // One result per stretch of speech, each with the language it was heard in.
            var languages: [String] = []
            for result in results where !result.language.isEmpty && !languages.contains(result.language) {
                languages.append(result.language)
            }
            return Transcription(text: results.map(\.text).joined(separator: " "), languages: languages)
        } catch {
            Log.transcription.error("Transcription failed: \(error.localizedDescription, privacy: .public)")
            throw TranscriberError.transcriptionFailed
        }
    }

    private func download(_ model: String, onStatus: @escaping @Sendable (TranscriberStatus) -> Void) async throws
        -> URL
    {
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

    /// The hints as a conditioning prompt, encoded the way WhisperKit's own CLI does:
    /// a leading space, special tokens removed. The decoder keeps only the last part of
    /// a long prompt.
    private static func promptTokens(for hints: [String], tokenizer: (any WhisperTokenizer)?) -> [Int]? {
        guard !hints.isEmpty, let tokenizer else { return nil }
        let tokens = tokenizer.encode(text: " " + hints.joined(separator: ", "))
            .filter { $0 < tokenizer.specialTokens.specialTokenBegin }
        return tokens.isEmpty ? nil : tokens
    }

    /// The folder of a fully downloaded copy of `model`, if there is one. Folders are
    /// named `<source>_whisper-<model>` four levels below the storage directory.
    nonisolated static func completedModelFolder(model: String, in storageDirectory: URL) -> URL? {
        let fileManager = FileManager.default
        guard
            let enumerator = fileManager.enumerator(
                at: storageDirectory,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsPackageDescendants, .skipsHiddenFiles]
            )
        else { return nil }

        for case let url as URL in enumerator {
            if enumerator.level >= 4 {
                enumerator.skipDescendants()
            }
            guard url.lastPathComponent.hasSuffix("-\(model)") else { continue }
            if fileManager.fileExists(atPath: url.appending(path: completeMarker).path) {
                return url
            }
        }
        return nil
    }
}
