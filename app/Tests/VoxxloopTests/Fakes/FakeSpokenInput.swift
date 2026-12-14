@testable import Voxxloop

@MainActor
final class FakeSpokenInput: SpokenInput {
    private var receive: (@MainActor (SpokenInputResult) async -> Void)?
    private(set) var listenCount = 0
    /// What is "said" when the recording is stopped.
    var transcript = "more casual"

    var isListening: Bool { receive != nil }

    func listen(_ receive: @escaping @MainActor (SpokenInputResult) async -> Void) async {
        listenCount += 1
        self.receive = receive
    }

    func finishListening() async {
        await end(with: .transcript(transcript))
    }

    func end(with result: SpokenInputResult) async {
        let receive = receive
        self.receive = nil
        await receive?(result)
    }
}
