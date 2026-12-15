import CryptoKit
import Foundation
import Testing

@testable import Voxxloop

/// Downloading, verifying and deleting the cleanup model, against a stub server.
@MainActor
struct CleanupModelStoreTests {
    private let directory = URL.temporaryDirectory.appending(path: "CleanupModelStoreTests-\(UUID().uuidString)")
    private let repository = "tests/model-\(UUID().uuidString)"
    private let weights = Data((0..<50_000).map { UInt8(truncatingIfNeeded: $0 &* 31) })
    private let config = Data(#"{"model_type":"qwen3_5"}"#.utf8)

    private func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func makeModel(revision: String = "abc123", weightsHash: String? = nil) -> CleanupModel {
        let manifest = CleanupModelManifest(
            upstream: .init(repository: "Qwen/Qwen3.5-4B", revision: "0", license: "Apache-2.0"),
            files: [
                .init(name: "config.json", bytes: Int64(config.count), sha256: sha256(config)),
                .init(name: "model.safetensors", bytes: Int64(weights.count), sha256: weightsHash ?? sha256(weights)),
            ])
        return CleanupModel(name: "Test", repository: repository, revision: revision, manifest: manifest)
    }

    private func serve(_ model: CleanupModel, weights served: Data? = nil) throws {
        ModelFileStub.serve(config, at: try #require(model.url(for: model.manifest.files[0])))
        ModelFileStub.serve(served ?? weights, at: try #require(model.url(for: model.manifest.files[1])))
    }

    private func makeStore(_ model: CleanupModel?) -> CleanupModelStore {
        CleanupModelStore(model: model, directory: directory, session: ModelFileStub.session())
    }

    private func finished(_ store: CleanupModelStore) async -> Bool {
        await eventually {
            if case .downloading = store.state { return false }
            return true
        }
    }

    @Test func downloadsAtThePinnedRevisionAndMarksTheFolderComplete() async throws {
        let model = makeModel()
        try serve(model)
        let store = makeStore(model)
        #expect(store.state == .notDownloaded)
        #expect(store.readyDirectory == nil)
        #expect(
            model.url(for: model.manifest.files[1])?.absoluteString
                == "https://huggingface.co/\(repository)/resolve/abc123/model.safetensors")

        store.download()
        #expect(await finished(store))

        #expect(store.state == .ready)
        #expect(store.readyDirectory == directory)
        #expect(try Data(contentsOf: directory.appending(path: "model.safetensors")) == weights)
        #expect(try Data(contentsOf: directory.appending(path: "config.json")) == config)
        // Another store, as after a relaunch, finds the model without a request.
        #expect(makeStore(model).state == .ready)
    }

    @Test func aDownloadGoesOnWhereItStopped() async throws {
        let model = makeModel()
        try serve(model)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try weights.prefix(20_000).write(to: directory.appending(path: "model.safetensors.part"))
        let store = makeStore(model)

        store.download()
        #expect(await finished(store))

        #expect(store.state == .ready)
        let url = try #require(model.url(for: model.manifest.files[1]))
        #expect(ModelFileStub.rangesRequested(for: url) == ["bytes=20000-"])
        #expect(try Data(contentsOf: directory.appending(path: "model.safetensors")) == weights)
    }

    @Test func aFileThatIsNotTheExpectedOneIsDeleted() async throws {
        let model = makeModel(weightsHash: String(repeating: "0", count: 64))
        try serve(model)
        let store = makeStore(model)

        store.download()
        #expect(await finished(store))

        #expect(store.state == .failed(CleanupModelError.verificationFailed.errorDescription ?? ""))
        #expect(store.readyDirectory == nil)
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "model.safetensors").path))
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "model.safetensors.part").path))
        #expect(
            !FileManager.default.fileExists(atPath: directory.appending(path: CleanupModelStore.completeMarker).path))
    }

    @Test func aMissingFileFailsTheDownload() async throws {
        let model = makeModel(revision: "missing")
        let store = makeStore(model)

        store.download()
        #expect(await finished(store))

        #expect(store.state == .failed(CleanupModelError.downloadFailed.errorDescription ?? ""))
    }

    @Test func aModelThatIsNotPublishedCannotBeDownloaded() {
        let store = makeStore(makeModel(revision: ""))
        store.download()
        #expect(store.state == .failed(CleanupModelError.notPublished.errorDescription ?? ""))
    }

    @Test func aFolderOfAnotherBuildIsNotTakenForThisOne() async throws {
        let model = makeModel()
        try serve(model)
        let store = makeStore(model)
        store.download()
        #expect(await finished(store))
        #expect(store.state == .ready)

        let newer = makeModel(weightsHash: String(repeating: "1", count: 64))
        #expect(makeStore(newer).state == .notDownloaded)
    }

    @Test func deletingRemovesTheModel() async throws {
        let model = makeModel()
        try serve(model)
        let store = makeStore(model)
        store.download()
        #expect(await finished(store))

        store.delete()

        #expect(store.state == .notDownloaded)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test func theSizeIsThatOfAllFiles() {
        #expect(makeStore(makeModel()).bytes == Int64(config.count + weights.count))
        #expect(makeStore(nil).bytes == 0)
    }

    @Test func theManifestInTheAppDescribesTheConversion() throws {
        let url = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../Sources/Voxxloop/Resources/cleanup-model.json").standardized
        let manifest = try JSONDecoder().decode(CleanupModelManifest.self, from: Data(contentsOf: url))
        #expect(manifest.upstream.repository == "Qwen/Qwen3.5-4B")
        #expect(manifest.upstream.license == "Apache-2.0")
        #expect(manifest.identity.count == 64)
        #expect(manifest.files.contains { $0.name == "tokenizer.json" })
        #expect(manifest.files.contains { $0.name == "LICENSE" })
        #expect(manifest.files.allSatisfy { $0.sha256.count == 64 && $0.bytes > 0 })
    }
}
