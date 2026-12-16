import Foundation
import Testing

@testable import Voxxloop

/// The history together with the recordings on disk.
@MainActor
struct HistoryAudioTests {
    private let defaults = UserDefaults(suiteName: "HistoryAudioTests-\(UUID())") ?? .standard
    private let url = URL.temporaryDirectory.appending(path: "HistoryAudioTests-\(UUID())")
    private let audio = [Float](repeating: 0.1, count: 16_000)

    private var log: HistoryLog { HistoryLog(url: url.appending(path: "history.jsonl"), legacyURL: nil) }

    /// A history as after a start of the app, on the same files each time.
    private func makeHistory(texts: Bool = true, audio: Bool = true) -> DictationHistory {
        let folder = RecordingFolder(url: url.appending(path: "Audio"), freeBytes: { _ in nil })
        let history = DictationHistory(
            defaults: defaults, log: log, recordings: RecordingLibrary(defaults: defaults, folder: folder))
        history.isEnabled = texts
        history.recordings.isEnabled = audio
        return history
    }

    private func remove() {
        try? FileManager.default.removeItem(at: url)
    }

    private var audioFiles: [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: url.appending(path: "Audio").path)) ?? []
    }

    private func save(in history: DictationHistory) async throws -> Recording {
        let result = await history.save(audio, details: RecordingDetails(duration: 1, speechModel: "base"))
        guard case .saved(let recording) = result else { throw CocoaError(.fileWriteUnknown) }
        return recording
    }

    /// Records a dictation with audio, `days` ago.
    @discardableResult
    private func record(
        _ text: String, mode: String = "email", daysAgo days: Double = 0, in history: DictationHistory
    ) async throws -> UUID {
        let recording = try await save(in: history)
        history.record(
            InsertedDictation(text: text, modeID: mode, modeName: mode, recording: recording),
            at: .now - days * 86_400)
        return recording.id
    }

    @Test func audioIsOffByDefaultAndThenNothingIsWritten() async {
        defer { remove() }
        let library = RecordingLibrary(defaults: defaults, folder: RecordingFolder(url: url.appending(path: "Audio")))
        #expect(!library.isEnabled)
        #expect(library.deletesAfterDays == nil)

        #expect(await library.save(audio, details: RecordingDetails(duration: 1)) == .off)
        #expect(!FileManager.default.fileExists(atPath: url.appending(path: "Audio").path))
    }

    @Test func keepingAudioIsOfferedOnceAndNotWhileItIsOn() {
        defer { remove() }
        #expect(!makeHistory(audio: true).takeOffer())
        #expect(makeHistory(audio: false).takeOffer())
        // Also not after a restart.
        #expect(!makeHistory(audio: false).takeOffer())
    }

    @Test func anEntryHasItsAudioAfterARestart() async throws {
        defer { remove() }
        let history = makeHistory()
        let id = try await record("Hello", in: history)

        let reopened = makeHistory()
        await reopened.loadRecordings()

        let entry = try #require(reopened.entries.first)
        #expect(entry.id == id)
        #expect(entry.recording == RecordingDetails(duration: 1, speechModel: "base"))
        #expect(reopened.hasAudio(entry))
        #expect(audioFiles == ["\(id.uuidString).m4a"])
    }

    @Test func audioIsKeptWithoutTextsWhenOnlyAudioIsOn() async throws {
        defer { remove() }
        let history = makeHistory(texts: false)
        try await record("Secret words", in: history)

        #expect(history.entries.map(\.text) == [""])
        #expect(history.hasAudio(try #require(history.entries.first)))
        #expect(try !String(contentsOf: log.url, encoding: .utf8).contains("Secret"))
    }

    @Test func aFailedDictationCanBeRetried() async throws {
        defer { remove() }
        let history = makeHistory()
        let recording = try await save(in: history)
        history.keep(UnfinishedDictation(recording: recording, failure: .notTranscribed))
        #expect(history.entries.map(\.failure) == [.notTranscribed])
        #expect(audioFiles == ["\(recording.id.uuidString).m4a"])

        let reprocessor = HistoryReprocessor(history: history) { samples, mode in
            #expect(samples.count == 16_000)
            return ReprocessedDictation(
                text: "Found again.", transcript: "found again", modeID: mode.id, modeName: mode.name,
                speechModel: "small", language: "en")
        }
        await reprocessor.run(try #require(history.entries.first), in: .email)

        let entry = try #require(makeHistory().entries.first)
        #expect(entry.text == "Found again.")
        #expect(entry.transcript == "found again")
        #expect(entry.failure == nil)
        #expect(entry.recording?.speechModel == "small")
        #expect(reprocessor.results.isEmpty)
    }

    @Test func aNewTextReplacesTheOldOneOnlyWhenAccepted() async throws {
        defer { remove() }
        let history = makeHistory()
        let id = try await record("Old text", in: history)
        let reprocessor = HistoryReprocessor(history: history) { _, mode in
            ReprocessedDictation(
                text: "New text", transcript: "New text", modeID: mode.id, modeName: mode.name, speechModel: "base")
        }
        let entry = try #require(history.entries.first)

        await reprocessor.run(entry, in: .message)
        #expect(history.entries.map(\.text) == ["Old text"])
        reprocessor.dismiss(id)
        #expect(reprocessor.results.isEmpty)

        await reprocessor.run(entry, in: .message)
        reprocessor.accept(id)
        #expect(history.entries.map(\.text) == ["New text"])
        #expect(history.entries.map(\.modeID) == ["message"])
        #expect(try !String(contentsOf: log.url, encoding: .utf8).contains("Old text"))
    }

    @Test func aFailedRetryLeavesTheEntryAndSaysWhy() async throws {
        defer { remove() }
        let history = makeHistory()
        let id = try await record("Old text", in: history)
        let reprocessor = HistoryReprocessor(history: history) { _, _ in throw TranscriberError.transcriptionFailed }

        await reprocessor.run(try #require(history.entries.first), in: .email)

        #expect(reprocessor.failures[id] == TranscriberError.transcriptionFailed.errorDescription)
        #expect(reprocessor.running == nil)
        #expect(history.entries.map(\.text) == ["Old text"])
    }

    @Test func aRecordingWithoutAnEntryIsFoundAtTheNextStart() async throws {
        defer { remove() }
        let recording = try await save(in: makeHistory())

        // The app ended while this was transcribed.
        let reopened = makeHistory()
        await reopened.loadRecordings()

        #expect(reopened.entries.map(\.id) == [recording.id])
        #expect(reopened.entries.map(\.failure) == [.interrupted])
        #expect(reopened.entries.first?.recording?.duration == 1)
        #expect(makeHistory().entries.count == 1)
    }

    @Test func nothingIsDeletedByDefault() async throws {
        defer { remove() }
        let history = makeHistory()
        let id = try await record("Ages ago", daysAgo: 4_000, in: history)
        history.deleteExpiredAudio()

        let reopened = makeHistory()
        await reopened.loadRecordings()
        #expect(reopened.recordings.files[id] != nil)
    }

    @Test func automaticDeletionRemovesOldAudioAndKeepsTheText() async throws {
        defer { remove() }
        let history = makeHistory()
        let old = try await record("Old", daysAgo: 31, in: history)
        let recent = try await record("Recent", daysAgo: 29, in: history)
        history.recordings.deletesAfterDays = 30
        history.deleteExpiredAudio()

        #expect(Set(history.recordings.files.keys) == [recent])
        #expect(history.entries.map(\.text) == ["Recent", "Old"])
        #expect(await eventually { audioFiles.allSatisfy { !$0.contains(old.uuidString) } })
    }

    @Test func deletingByRuleCombinesAgeAndMode() async throws {
        defer { remove() }
        let history = makeHistory()
        try await record("A", mode: "email", daysAgo: 10, in: history)
        let email = try await record("B", mode: "email", daysAgo: 1, in: history)
        let message = try await record("C", mode: "message", daysAgo: 10, in: history)
        let rule = RecordingRule(days: 7, modeID: "email")
        #expect(history.entriesWithAudio(matching: rule).map(\.text) == ["A"])

        history.deleteAudio(matching: rule)

        #expect(Set(history.recordings.files.keys) == [email, message])
        #expect(history.entries.count == 3)

        history.deleteAudio(matching: RecordingRule())
        #expect(history.recordings.files.isEmpty)
        #expect(history.entries.count == 3)
    }

    @Test func anEntryThatWasOnlyAudioGoesWithIt() async throws {
        defer { remove() }
        let history = makeHistory()
        history.keep(UnfinishedDictation(recording: try await save(in: history), failure: .notTranscribed))
        try await record("Text", in: history)

        history.deleteAudio(matching: RecordingRule())

        #expect(history.entries.map(\.text) == ["Text"])
        #expect(makeHistory().entries.map(\.text) == ["Text"])
    }

    @Test func deletingAnEntryDeletesItsAudioAndItsLine() async throws {
        defer { remove() }
        let history = makeHistory()
        let first = try await record("First", in: history)
        let second = try await record("Second", in: history)

        history.delete(first)

        #expect(history.entries.map(\.text) == ["Second"])
        #expect(makeHistory().entries.map(\.text) == ["Second"])
        #expect(await eventually { audioFiles.allSatisfy { $0.contains(second.uuidString) } })
    }

    @Test func clearingTheHistoryDeletesAllAudio() async throws {
        defer { remove() }
        let history = makeHistory()
        try await record("First", in: history)
        try await record("Second", in: history)

        history.clear()

        #expect(history.entries.isEmpty)
        #expect(history.recordings.totalBytes == 0)
        #expect(await eventually { audioFiles.isEmpty })
    }
}
