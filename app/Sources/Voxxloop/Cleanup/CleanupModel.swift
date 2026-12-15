import Foundation

/// The cleanup model for this Mac: Qwen3.5 4B, converted by baseloop from the upstream
/// release to MLX, text only, 4 bit (SPEC section 5, Cleanup on this Mac). A new version
/// means a new conversion, a new evaluation and a new revision here.
struct CleanupModel: Equatable, Sendable {
    let name: String
    /// The Hugging Face repository of our conversion.
    let repository: String
    /// The commit of that repository the app downloads. Pinned, so that the files are
    /// the ones the manifest describes.
    let revision: String
    let manifest: CleanupModelManifest

    /// The memory a Mac should have for it, next to the speech model.
    static let recommendedMemory: UInt64 = 16 * 1_024 * 1_024 * 1_024

    static let qwen: CleanupModel? = CleanupModelManifest.bundled.map {
        CleanupModel(
            name: "Qwen3.5 4B", repository: "baseloop/voxxloop-qwen3.5-4b-mlx-4bit",
            revision: "d852f3d59227f1edceb4cf424c58960944655775", manifest: $0)
    }

    /// Where the model is downloaded to, next to the speech models.
    static let storageDirectory = SpeechModel.storageDirectory
        .appending(path: "cleanup", directoryHint: .isDirectory)
        .appending(path: "qwen3.5-4b-mlx-4bit", directoryHint: .isDirectory)

    /// Whether the app can download it: the conversion has been published and pinned.
    var isPublished: Bool { !revision.isEmpty }

    func url(for file: CleanupModelManifest.File) -> URL? {
        URL(string: "https://huggingface.co/\(repository)/resolve/\(revision)/\(file.name)")
    }

    var repositoryURL: URL? { URL(string: "https://huggingface.co/\(repository)") }
    var upstreamURL: URL? { URL(string: "https://huggingface.co/\(manifest.upstream.repository)") }
}
