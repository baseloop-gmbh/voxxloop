import Foundation
import Testing

@testable import Voxxloop

/// What a dictation does for quick actions: it records a spoken correction, and it runs
/// an action whose name was said while text was selected.
@MainActor
struct QuickActionDictationTests {
    private func makeController(
        transcriber: FakeTranscriber = FakeTranscriber(result: .success("more casual")),
        inserter: FakeTextInserter = FakeTextInserter(),
        polisher: FakePolisher = FakePolisher(availability: .disabled),
        contextCapture: FakeContextCapture = FakeContextCapture(),
        settings: DictationSettings = DictationSettings()
    ) async -> DictationController {
        let controller = DictationController(
            recorder: FakeAudioRecorder(),
            transcriber: transcriber,
            inserter: inserter,
            modeResolver: FakeModeResolver(),
            polisher: polisher,
            contextCapture: contextCapture,
            settings: { settings }
        )
        await controller.prepare()
        return controller
    }

    // MARK: A spoken correction

    @Test func aCorrectionIsTranscribedAndHandedOverNotInserted() async {
        let inserter = FakeTextInserter()
        let polisher = FakePolisher()
        let controller = await makeController(inserter: inserter, polisher: polisher)
        var received: [SpokenInputResult] = []

        await controller.listen { received.append($0) }
        #expect(controller.state == .recording)
        #expect(controller.isListeningForAction)
        #expect(controller.mode == nil)

        await controller.finishListening()
        #expect(received == [.transcript("more casual")])
        #expect(controller.state == .idle)
        #expect(!controller.isListeningForAction)
        #expect(inserter.inserted.isEmpty)
        #expect(inserter.preparedCount == 0)
        #expect(polisher.requests.isEmpty)
        #expect(controller.lastText == nil)
    }

    @Test func theDictationKeyEndsACorrectionToo() async {
        let controller = await makeController()
        var received: [SpokenInputResult] = []
        await controller.listen { received.append($0) }
        await controller.toggle()
        #expect(received == [.transcript("more casual")])
    }

    @Test func aCancelledCorrectionIsReportedWithoutTheCancelledLabel() async {
        let controller = await makeController()
        var received: [SpokenInputResult] = []
        await controller.listen { received.append($0) }
        await controller.cancel()

        #expect(received == [.cancelled])
        #expect(controller.state == .idle)
        #expect(!controller.isListeningForAction)
    }

    @Test func cancellingTheListeningLeavesAnOrdinaryDictationAlone() async {
        let controller = await makeController()
        var received: [SpokenInputResult] = []
        await controller.listen { received.append($0) }
        await controller.cancelListening()
        #expect(received == [.cancelled])
        #expect(controller.state == .idle)

        await controller.toggle()
        await controller.cancelListening()
        #expect(controller.state == .recording)
    }

    @Test func aCorrectionThatWasNotUnderstoodIsReportedToTheAction() async {
        let controller = await makeController(transcriber: FakeTranscriber(result: .success("  ")))
        var received: [SpokenInputResult] = []
        await controller.listen { received.append($0) }
        await controller.finishListening()

        #expect(await eventually { !received.isEmpty })
        #expect(received == [.failed(DictationError.nothingRecognized.errorDescription ?? "")])
        #expect(controller.state == .idle)
    }

    @Test func theNextDictationIsAnOrdinaryOneAgain() async {
        let inserter = FakeTextInserter()
        let controller = await makeController(inserter: inserter)
        var received: [SpokenInputResult] = []
        await controller.listen { received.append($0) }
        await controller.finishListening()

        await controller.toggle()
        #expect(!controller.isListeningForAction)
        await controller.toggle()
        #expect(inserter.inserted == ["more casual"])
        #expect(received.count == 1)
    }

    @Test func finishListeningDoesNotStopAnOrdinaryDictation() async {
        let controller = await makeController()
        await controller.toggle()
        await controller.finishListening()
        #expect(controller.state == .recording)
    }

    // MARK: An action by name

    private static let selected = CapturedContext(selection: "Selected text.", clipboard: nil, wasShortened: false)
    private static let withContext = DictationSettings(
        context: ContextOptions(useSelection: true, useClipboard: false))

    @Test func theNameOfAnActionSaidWithASelectionRunsItInsteadOfInserting() async {
        let inserter = FakeTextInserter()
        let polisher = FakePolisher()
        let controller = await makeController(
            transcriber: FakeTranscriber(result: .success("Translate.")), inserter: inserter, polisher: polisher,
            contextCapture: FakeContextCapture(Self.selected), settings: Self.withContext)
        var asked: [(String, CapturedContext)] = []
        controller.onSpokenAction = { transcript, context in
            asked.append((transcript, context))
            return true
        }

        await controller.toggle()
        await controller.toggle()

        #expect(asked.count == 1)
        #expect(asked.first?.0 == "Translate.")
        #expect(asked.first?.1 == Self.selected)
        #expect(controller.state == .idle)
        #expect(inserter.inserted.isEmpty)
        #expect(polisher.requests.isEmpty)
    }

    @Test func anythingElseSaidWithASelectionIsADictationAsBefore() async {
        let polisher = FakePolisher(result: .success("Reply."), kind: .replacement)
        let inserter = FakeTextInserter()
        let controller = await makeController(
            transcriber: FakeTranscriber(result: .success("reply that I agree")), inserter: inserter,
            polisher: polisher, contextCapture: FakeContextCapture(Self.selected), settings: Self.withContext)
        controller.onSpokenAction = { _, _ in false }

        await controller.toggle()
        await controller.toggle()

        #expect(polisher.requests.count == 1)
        #expect(inserter.inserted == ["Reply."])
    }

    @Test func withoutASelectionNoActionIsLookedFor() async {
        let inserter = FakeTextInserter()
        let controller = await makeController(
            transcriber: FakeTranscriber(result: .success("Translate")), inserter: inserter,
            polisher: FakePolisher(result: .success("Translate")), settings: Self.withContext)
        var asked = 0
        controller.onSpokenAction = { _, _ in
            asked += 1
            return true
        }

        await controller.toggle()
        await controller.toggle()

        #expect(asked == 0)
        #expect(inserter.inserted == ["Translate"])
    }
}
