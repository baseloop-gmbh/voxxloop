import Foundation
import Observation

/// The audio settings of the history and the list of recordings on this Mac. Keeping
/// audio is off by default; kept audio stays until the user deletes it or chooses an age
/// after which it is deleted. `DictationHistory` decides which recordings belong to what.
@MainActor
@Observable
final class RecordingLibrary {
    private static let enabledKey = "historyAudioEnabled"
    private static let deletionKey = "historyAudioDeletionDays"
    private static let offeredKey = "historyAudioOffered"

    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Self.enabledKey) }
    }

    /// Recordings older than this many days are deleted; `nil` keeps them all.
    var deletesAfterDays: Int? {
        didSet { defaults.set(deletesAfterDays, forKey: Self.deletionKey) }
    }

    private(set) var files: [UUID: RecordingFile] = [:]
    /// Whether the last recording was not saved because the disk is nearly full.
    private(set) var isDiskNearlyFull = false

    let folder: RecordingFolder?
    @ObservationIgnored private let defaults: UserDefaults

    /// - Parameter folder: `nil` keeps no audio at all, for tests.
    init(defaults: UserDefaults = .standard, folder: RecordingFolder?) {
        self.defaults = defaults
        self.folder = folder
        self.isEnabled = defaults.bool(forKey: Self.enabledKey)
        self.deletesAfterDays = defaults.object(forKey: Self.deletionKey) as? Int
    }

    var totalBytes: Int64 {
        files.values.reduce(0) { $0 + $1.bytes }
    }

    func bytes(of ids: some Sequence<UUID>) -> Int64 {
        ids.reduce(0) { $0 + (files[$1]?.bytes ?? 0) }
    }

    /// True the first time a dictation was lost while audio was not kept, on this Mac and
    /// not only since the last start.
    func takeOffer() -> Bool {
        guard !isEnabled, !defaults.bool(forKey: Self.offeredKey) else { return false }
        defaults.set(true, forKey: Self.offeredKey)
        return true
    }

    func save(_ audio: [Float], details: RecordingDetails) async -> RecordingSaveResult {
        guard isEnabled, let folder else { return .off }
        let id = UUID()
        let start = ContinuousClock.now
        do {
            files[id] = try await folder.save(audio, id: id)
            isDiskNearlyFull = false
            Log.timing("save audio", since: start, logger: Log.audio)
            return .saved(Recording(id: id, details: details))
        } catch RecordingFolder.Failure.lowDiskSpace {
            isDiskNearlyFull = true
            Log.audio.error("Audio not kept: little disk space left")
            return .lowDiskSpace
        } catch {
            Log.audio.error("Audio not kept: \(error.localizedDescription, privacy: .public)")
            return .failed
        }
    }

    func delete(_ ids: some Collection<UUID> & Sendable) {
        guard !ids.isEmpty else { return }
        for id in ids {
            files[id] = nil
        }
        guard let folder else { return }
        Task {
            await folder.delete(ids)
            await checkDiskSpace()
        }
    }

    /// Takes the warning back once there is room again.
    func checkDiskSpace() async {
        guard isDiskNearlyFull, let folder else { return }
        isDiskNearlyFull = await folder.isNearlyFull()
    }

    /// Reads the folder once at launch.
    /// - Returns: The recordings that were not known yet, so without those of a dictation
    ///   that has started meanwhile.
    func scan() async -> [UUID: RecordingFile] {
        guard let folder else { return [:] }
        let found = await folder.scan().filter { files[$0.key] == nil }
        files.merge(found) { current, _ in current }
        return found
    }

    /// The recording as the speech model takes it, read off the main actor.
    nonisolated func samples(of file: RecordingFile) async throws -> [Float] {
        try RecordingCodec.read(file.url)
    }
}
