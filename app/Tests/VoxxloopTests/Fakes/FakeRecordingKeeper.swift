import Foundation

@testable import Voxxloop

@MainActor
final class FakeRecordingKeeper: RecordingKeeper {
    var isKeepingAudio = true
    var offers = 0
    private let result: RecordingSaveResult?
    private let gate: Gate?

    private(set) var saved: [Recording] = []
    private(set) var discarded: [Recording] = []
    private(set) var kept: [UnfinishedDictation] = []

    /// - Parameter result: What saving gives; `nil` for a saved recording.
    /// - Parameter gate: If set, `save` waits until the gate is opened.
    init(result: RecordingSaveResult? = nil, gate: Gate? = nil) {
        self.result = result
        self.gate = gate
    }

    func takeOffer() -> Bool {
        offers += 1
        return offers == 1
    }

    func save(_ audio: [Float], details: RecordingDetails) async -> RecordingSaveResult {
        await gate?.wait()
        if let result { return result }
        let recording = Recording(id: UUID(), details: details)
        saved.append(recording)
        return .saved(recording)
    }

    func discard(_ recording: Recording) {
        discarded.append(recording)
    }

    func keep(_ dictation: UnfinishedDictation) {
        kept.append(dictation)
    }
}
