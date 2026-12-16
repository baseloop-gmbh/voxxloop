import Foundation

/// The recordings on disk, one file per dictation, named after the ID of its history entry.
///
/// A file is written under a temporary name and renamed when it is complete, so a file
/// with a proper name can always be read.
actor RecordingFolder {
    private static let fileExtension = "m4a"
    private static let partialPrefix = "partial-"

    /// With less free space than this, no more audio is saved.
    static let minimumFreeBytes: Int64 = 5_000_000_000

    enum Failure: Error {
        case lowDiskSpace
    }

    static let standard = RecordingFolder(
        url: URL.applicationSupportDirectory
            .appending(path: "voxxloop", directoryHint: .isDirectory)
            .appending(path: "Audio", directoryHint: .isDirectory))

    nonisolated let url: URL
    private let freeBytes: @Sendable (URL) -> Int64?

    /// - Parameter freeBytes: The free space on the volume of a folder that exists.
    init(url: URL, freeBytes: @escaping @Sendable (URL) -> Int64? = RecordingFolder.availableBytes) {
        self.url = url
        self.freeBytes = freeBytes
    }

    func save(_ samples: [Float], id: UUID) throws -> RecordingFile {
        try prepare()
        guard !isNearlyFull() else { throw Failure.lowDiskSpace }
        let partial = url.appending(path: "\(Self.partialPrefix)\(id.uuidString).\(Self.fileExtension)")
        let final = fileURL(id)
        do {
            try RecordingCodec.write(samples, to: partial)
            try FileManager.default.moveItem(at: partial, to: final)
        } catch {
            try? FileManager.default.removeItem(at: partial)
            throw error
        }
        return try describe(final)
    }

    func isNearlyFull() -> Bool {
        freeBytes(url).map { $0 < Self.minimumFreeBytes } ?? false
    }

    func delete(_ ids: some Sequence<UUID> & Sendable) {
        for id in ids {
            try? FileManager.default.removeItem(at: fileURL(id))
        }
    }

    /// Every complete recording. What an interrupted write left behind is removed.
    func scan() -> [UUID: RecordingFile] {
        let urls =
            (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
        var files: [UUID: RecordingFile] = [:]
        for file in urls where file.pathExtension == Self.fileExtension {
            if file.lastPathComponent.hasPrefix(Self.partialPrefix) {
                try? FileManager.default.removeItem(at: file)
            } else if let id = UUID(uuidString: file.deletingPathExtension().lastPathComponent) {
                files[id] = try? describe(file)
            }
        }
        return files
    }

    /// Creates the folder and keeps it out of Time Machine: a deleted recording should
    /// not live on in a backup.
    private func prepare() throws {
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        var folder = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
    }

    private func fileURL(_ id: UUID) -> URL {
        url.appending(path: "\(id.uuidString).\(Self.fileExtension)")
    }

    private func describe(_ file: URL) throws -> RecordingFile {
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
        return RecordingFile(
            url: file, bytes: (attributes[.size] as? NSNumber)?.int64Value ?? 0,
            created: attributes[.creationDate] as? Date ?? .now)
    }

    /// What macOS would make free for something the user wants to keep, purgeable files
    /// included.
    static func availableBytes(at url: URL) -> Int64? {
        let values = try? url.resourceValues(forKeys: [
            .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey,
        ])
        // Some volumes, such as network ones, report 0 for the first.
        if let important = values?.volumeAvailableCapacityForImportantUsage, important > 0 { return important }
        return values?.volumeAvailableCapacity.map(Int64.init)
    }
}
