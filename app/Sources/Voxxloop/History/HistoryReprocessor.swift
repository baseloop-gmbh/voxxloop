import Foundation
import Observation

/// Transcribes kept recordings again, one at a time. An entry without a text takes the
/// result at once; for any other it is shown first, so that no text is lost to a worse one.
@MainActor
@Observable
final class HistoryReprocessor {
    private(set) var running: HistoryEntry.ID?
    /// Results that wait for the user to take or drop them.
    private(set) var results: [HistoryEntry.ID: ReprocessedDictation] = [:]
    /// Why the last try on an entry gave nothing, as one sentence.
    private(set) var failures: [HistoryEntry.ID: String] = [:]

    @ObservationIgnored private let history: DictationHistory
    @ObservationIgnored private let process: @MainActor ([Float], Mode) async throws -> ReprocessedDictation

    init(
        history: DictationHistory,
        process: @escaping @MainActor ([Float], Mode) async throws -> ReprocessedDictation
    ) {
        self.history = history
        self.process = process
    }

    func run(_ entry: HistoryEntry, in mode: Mode) async {
        guard running == nil, let file = history.recordings.files[entry.id] else { return }
        running = entry.id
        results[entry.id] = nil
        failures[entry.id] = nil
        defer { running = nil }
        do {
            let audio = try await history.recordings.samples(of: file)
            let result = try await process(audio, mode)
            // Deleted meanwhile.
            guard history.entries.contains(where: { $0.id == entry.id }) else { return }
            if entry.text.isEmpty {
                history.apply(result, to: entry.id)
                // Not in the entry: texts are not kept, or cleanup did not run and says why.
                if !history.isEnabled || result.notice != nil { results[entry.id] = result }
            } else {
                results[entry.id] = result
            }
        } catch {
            Log.dictation.error(
                "Processing a recording again failed (\(String(describing: type(of: error)), privacy: .public))")
            failures[entry.id] =
                (error as? any LocalizedError)?.errorDescription
                ?? String(localized: "The recording could not be read.")
        }
    }

    /// Puts the result in place of the entry's text.
    func accept(_ id: HistoryEntry.ID) {
        guard let result = results.removeValue(forKey: id) else { return }
        history.apply(result, to: id)
    }

    func dismiss(_ id: HistoryEntry.ID) {
        results[id] = nil
        failures[id] = nil
    }
}
