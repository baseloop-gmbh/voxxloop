import AppKit
import Foundation
import Observation

/// The cleanup model on disk: whether it is there, downloading it when the user asks
/// for it, and deleting it. Downloaded once into Application Support, like the speech
/// models; the download is the only request the local backend ever makes.
@MainActor
@Observable
final class CleanupModelStore {
    enum State: Equatable, Sendable {
        case notDownloaded
        /// Progress from 0 to 1.
        case downloading(Double)
        case ready
        /// A short, user-facing sentence.
        case failed(String)
    }

    /// Written into the folder once every file is there and verified. Holds the
    /// identity of the build, so a folder of an older build is not taken for this one.
    nonisolated static let completeMarker = ".voxxloop-download-complete"

    private(set) var state: State = .notDownloaded
    let model: CleanupModel?
    let directory: URL

    @ObservationIgnored private let session: URLSession
    @ObservationIgnored private var downloadTask: Task<Void, Never>?

    init(
        model: CleanupModel? = .qwen, directory: URL = CleanupModel.storageDirectory, session: URLSession = .shared
    ) {
        self.model = model
        self.directory = directory
        self.session = session
        refresh()
    }

    /// The folder to load the model from, once it is complete.
    var readyDirectory: URL? { state == .ready ? directory : nil }

    /// The size of the download.
    var bytes: Int64 { model?.manifest.totalBytes ?? 0 }

    /// Whether this Mac has the memory the model should have next to the speech model.
    var hasRecommendedMemory: Bool {
        ProcessInfo.processInfo.physicalMemory >= CleanupModel.recommendedMemory
    }

    /// Looks at the disk again. A running download is left alone.
    func refresh() {
        if case .downloading = state { return }
        if case .failed = state, !isComplete { return }
        state = isComplete ? .ready : .notDownloaded
    }

    private var isComplete: Bool {
        guard let model, !model.manifest.identity.isEmpty,
            let marker = try? String(contentsOf: directory.appending(path: Self.completeMarker), encoding: .utf8)
        else { return false }
        return marker.trimmingCharacters(in: .whitespacesAndNewlines) == model.manifest.identity
    }

    /// Starts the download, or goes on with one that was interrupted. Only ever called
    /// because the user asked for it.
    func download() {
        guard downloadTask == nil, state != .ready else { return }
        guard let model, model.isPublished else {
            state = .failed(CleanupModelError.notPublished.errorDescription ?? "")
            return
        }
        state = .downloading(0)
        let directory = directory
        let session = session
        downloadTask = Task { [weak self] in
            let start = ContinuousClock.now
            do {
                try await Self.fetch(model, into: directory, session: session) { fraction in
                    Task { @MainActor in self?.report(fraction) }
                }
                Log.timing("cleanup model download", since: start, logger: Log.cleanup)
                self?.finish(.ready)
            } catch is CancellationError {
                self?.finish(.notDownloaded)
            } catch {
                Log.cleanup.error("Cleanup model download failed: \(String(describing: error), privacy: .public)")
                let message = (error as? CleanupModelError ?? .downloadFailed).errorDescription ?? ""
                self?.finish(.failed(message))
            }
        }
    }

    /// Stops a running download. What is on disk stays, so that it can go on later.
    func cancelDownload() {
        downloadTask?.cancel()
    }

    /// Deletes the model and whatever part of it was downloaded.
    func delete() {
        downloadTask?.cancel()
        downloadTask = nil
        do {
            if FileManager.default.fileExists(atPath: directory.path) {
                try FileManager.default.removeItem(at: directory)
            }
            Log.cleanup.info("Deleted the cleanup model")
        } catch {
            Log.cleanup.error("Could not delete the cleanup model: \(error.localizedDescription, privacy: .public)")
        }
        state = .notDownloaded
    }

    func showInFinder() {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([directory])
    }

    private func finish(_ state: State) {
        downloadTask = nil
        self.state = state
    }

    /// Whole percents are enough for a progress bar and keep it from redrawing constantly.
    private func report(_ fraction: Double) {
        guard case .downloading(let shown) = state else { return }
        let percent = (fraction * 100).rounded(.down) / 100
        if percent > shown {
            state = .downloading(percent)
        }
    }

    /// Downloads every file of the manifest, one after the other, and marks the folder
    /// as complete when all of them are verified.
    private nonisolated static func fetch(
        _ model: CleanupModel, into directory: URL, session: URLSession,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            throw CleanupModelError.storageFailed
        }
        let total = max(model.manifest.totalBytes, 1)
        var done: Int64 = 0
        // The small files first: a wrong repository or revision fails at once.
        for file in model.manifest.files.sorted(by: { $0.bytes < $1.bytes }) {
            guard let url = model.url(for: file) else { throw CleanupModelError.downloadFailed }
            let before = done
            let download = ModelFileDownload(
                from: url, to: directory.appending(path: file.name), expecting: file, session: session
            ) { bytes in
                onProgress(Double(before + bytes) / Double(total))
            }
            do {
                try await download.run()
            } catch let error as CleanupModelError {
                throw error
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                throw CleanupModelError.downloadFailed
            }
            done += file.bytes
        }
        do {
            try Data(model.manifest.identity.utf8).write(to: directory.appending(path: completeMarker))
        } catch {
            throw CleanupModelError.storageFailed
        }
    }
}
