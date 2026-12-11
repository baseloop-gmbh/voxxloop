import Foundation

/// A WhisperKit model the user can choose. The sizes are the download sizes, measured
/// on the model repository.
struct SpeechModel: Identifiable, Hashable, Sendable {
    /// The WhisperKit variant name; also the end of the model's folder name.
    let id: String
    let name: String
    let megabytes: Int
    let summary: String

    /// Multilingual large-v3 turbo, recommended by WhisperKit for macOS.
    static let largeTurbo = SpeechModel(
        id: "large-v3-v20240930_turbo", name: "Whisper large-v3 turbo", megabytes: 1_640,
        summary: String(localized: "Most accurate. Recommended."))
    static let largeTurboCompressed = SpeechModel(
        id: "large-v3-v20240930_turbo_632MB", name: "Whisper large-v3 turbo (compressed)", megabytes: 650,
        summary: String(localized: "A third of the size, slightly less accurate."))
    static let small = SpeechModel(
        id: "small", name: "Whisper small", megabytes: 490,
        summary: String(localized: "Faster on older Macs, noticeably less accurate."))
    static let base = SpeechModel(
        id: "base", name: "Whisper base", megabytes: 150,
        summary: String(localized: "Fastest and smallest, least accurate."))

    static let all: [SpeechModel] = [.largeTurbo, .largeTurboCompressed, .small, .base]
    static let `default` = SpeechModel.largeTurbo

    static func model(id: String) -> SpeechModel? {
        all.first { $0.id == id }
    }

    /// Where models are downloaded to.
    static let storageDirectory = URL.applicationSupportDirectory
        .appending(path: "voxxloop", directoryHint: .isDirectory)
        .appending(path: "Models", directoryHint: .isDirectory)
}
