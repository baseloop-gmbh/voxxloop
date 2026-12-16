import Foundation
import Testing

@testable import Voxxloop

struct RecordingFolderTests {
    private let url = URL.temporaryDirectory.appending(path: "RecordingFolderTests-\(UUID())")

    /// Three seconds of a 440 Hz tone.
    private let tone = (0..<48_000).map { sinf(Float($0) * 2 * .pi * 440 / 16_000) * 0.5 }

    private func makeFolder(free: Int64? = nil) -> RecordingFolder {
        RecordingFolder(url: url, freeBytes: { _ in free })
    }

    private func remove() {
        try? FileManager.default.removeItem(at: url)
    }

    private var fileNames: [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []).sorted()
    }

    /// 16 bits are kept, so the second time round nothing changes any more.
    @Test func savesAndReadsBackTheSameSamples() async throws {
        defer { remove() }
        let id = UUID()
        let file = try await makeFolder().save(tone, id: id)

        let samples = try RecordingCodec.read(file.url)

        #expect(samples.count == tone.count)
        #expect(zip(samples, tone).allSatisfy { abs($0 - $1) < 0.001 })
        #expect(file.bytes < 96_000)
        let again = try await makeFolder().save(samples, id: UUID())
        #expect(try RecordingCodec.read(again.url) == samples)
        #expect(RecordingCodec.duration(of: file.url) == 3)
    }

    @Test func savesNothingWhenTheDiskIsNearlyFull() async {
        defer { remove() }
        await #expect(throws: RecordingFolder.Failure.lowDiskSpace) {
            try await makeFolder(free: RecordingFolder.minimumFreeBytes - 1).save(tone, id: UUID())
        }
        #expect(fileNames.isEmpty)
    }

    @Test func isLeftOutOfBackups() async throws {
        defer { remove() }
        _ = try await makeFolder().save(tone, id: UUID())

        #expect(try url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }

    @Test func scanningCleansUpAfterAnInterruptedWrite() async throws {
        defer { remove() }
        let folder = makeFolder()
        let id = UUID()
        _ = try await folder.save(tone, id: id)
        try Data("x".utf8).write(to: url.appending(path: "partial-\(UUID().uuidString).m4a"))
        try Data().write(to: url.appending(path: "notes.txt"))

        let files = await folder.scan()

        #expect(files.keys.map(\.self) == [id])
        #expect(fileNames == ["\(id.uuidString).m4a", "notes.txt"])
    }
}
