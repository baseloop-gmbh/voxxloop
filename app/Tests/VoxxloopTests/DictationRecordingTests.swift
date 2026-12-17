import Foundation
import Testing

@testable import Voxxloop

/// What the controller does with the audio of a dictation, whatever becomes of it.
@MainActor
struct DictationRecordingTests {
    private let keeper = FakeRecordingKeeper()

    private func makeController(
        transcriber: FakeTranscriber = FakeTranscriber(),
        inserter: FakeTextInserter = FakeTextInserter(),
        polisher: FakePolisher = FakePolisher(availability: .disabled),
        contextCapture: FakeContextCapture = FakeContextCapture(),
        targetReader: FakeDictationTargetReader? = nil,
        keeper: FakeRecordingKeeper? = nil,
        settings: DictationSettings = DictationSettings()
    ) async -> DictationController {
        let controller = DictationController(
            recorder: FakeAudioRecorder(), transcriber: transcriber, inserter: inserter,
            modeResolver: FakeModeResolver(), polisher: polisher, contextCapture: contextCapture,
            targetReader: targetReader, recordings: keeper ?? self.keeper, settings: { settings })
        await controller.prepare()
        return controller
    }

    private func dictate(_ controller: DictationController, writing: Bool = false) async {
        await controller.start(writing: writing)
        await controller.stop()
    }

    @Test func anInsertedDictationNamesItsRecording() async throws {
        let controller = await makeController(
            transcriber: FakeTranscriber(languages: ["de"]), settings: DictationSettings(microphone: "Studio Mic"))
        var inserted: [InsertedDictation] = []
        controller.onInserted = { inserted.append($0) }

        await dictate(controller)

        let recording = try #require(inserted.first?.recording)
        #expect(recording.id == keeper.saved.first?.id)
        #expect(
            recording.details
                == RecordingDetails(
                    duration: 1, speechModel: SpeechModel.default.id, language: "de", microphone: "Studio Mic"))
        #expect(keeper.kept.isEmpty)
        #expect(keeper.discarded.isEmpty)
    }

    @Test func theTargetGoesWithAnInsertedAndWithAFailedDictation() async {
        let target = DictationTarget(appName: "Terminal", windowTitle: "shop")
        let reader = FakeDictationTargetReader(target)
        let settings = DictationSettings(readsTarget: true)
        let controller = await makeController(targetReader: reader, settings: settings)
        var inserted: [InsertedDictation] = []
        controller.onInserted = { inserted.append($0) }
        await dictate(controller)
        #expect(inserted.first?.target == target)

        let failing = await makeController(
            transcriber: FakeTranscriber(result: .success("")), targetReader: reader, settings: settings)
        await dictate(failing)
        #expect(keeper.kept.first?.target == target)
        #expect(reader.count == 2)
    }

    @Test func theTargetIsNotReadUnlessItIsKept() async {
        let reader = FakeDictationTargetReader(DictationTarget(appName: "Terminal"))
        let controller = await makeController(targetReader: reader)
        await dictate(controller)
        #expect(reader.count == 0)
    }

    @Test func theAudioIsSavedBeforeItIsTranscribed() async {
        let gate = Gate()
        let transcriber = FakeTranscriber()
        let controller = await makeController(transcriber: transcriber, keeper: FakeRecordingKeeper(gate: gate))

        await controller.start()
        let stopping = Task { await controller.stop() }
        #expect(await eventually { controller.state == .transcribing })
        try? await Task.sleep(for: .milliseconds(20))
        #expect(await transcriber.transcribeCount == 0)
        await gate.open()
        await stopping.value

        #expect(await transcriber.transcribeCount == 1)
    }

    @Test func nothingIsSavedWhileAudioIsNotKept() async {
        keeper.isKeepingAudio = false
        let controller = await makeController(
            transcriber: FakeTranscriber(result: .failure(TranscriberError.transcriptionFailed)))

        await dictate(controller)

        #expect(keeper.saved.isEmpty)
        #expect(keeper.kept.isEmpty)
    }

    @Test func aFailedTranscriptionIsKept() async {
        let controller = await makeController(
            transcriber: FakeTranscriber(result: .failure(TranscriberError.transcriptionFailed)))

        await dictate(controller)

        #expect(keeper.kept.map(\.failure) == [.notTranscribed])
        #expect(keeper.kept.first?.recording == keeper.saved.first)
        #expect(keeper.kept.first?.modeID == Mode.defaultID)
        #expect(controller.state == .failed(TranscriberError.transcriptionFailed.errorDescription ?? ""))
    }

    @Test func keepingAudioIsOfferedOnceWhenADictationIsLost() async {
        keeper.isKeepingAudio = false
        let controller = await makeController(
            transcriber: FakeTranscriber(result: .failure(TranscriberError.transcriptionFailed)))
        let plain = TranscriberError.transcriptionFailed.errorDescription ?? ""

        await dictate(controller)
        guard case .failed(let message) = controller.state else {
            Issue.record("The dictation did not fail")
            return
        }
        #expect(message.hasPrefix(plain + " "))
        #expect(OverlayPresenter.duration(of: message) == OverlayPresenter.longFailureDuration)

        await dictate(controller)
        #expect(controller.state == .failed(plain))
    }

    @Test func nothingIsOfferedWhenTheAudioIsKeptOrNothingWasSaid() async {
        await dictate(
            await makeController(
                transcriber: FakeTranscriber(result: .failure(TranscriberError.transcriptionFailed))))
        keeper.isKeepingAudio = false
        await dictate(await makeController(transcriber: FakeTranscriber(result: .success(""))))

        #expect(keeper.offers == 0)
    }

    @Test func aRecordingWithoutRecognisedSpeechIsKept() async {
        let controller = await makeController(transcriber: FakeTranscriber(result: .success(" [BLANK_AUDIO] ")))

        await dictate(controller)

        #expect(keeper.kept.map(\.failure) == [.nothingRecognized])
        #expect(keeper.kept.first?.text == "")
    }

    @Test func aTextThatCouldNotBeInsertedIsKeptWithItsTranscript() async {
        let controller = await makeController(
            inserter: FakeTextInserter(error: TextInserterError.accessibilityNotGranted),
            polisher: .cleaning(model: "test-model"))

        await dictate(controller)

        #expect(keeper.kept.map(\.text) == ["Hello, world."])
        #expect(keeper.kept.first?.transcript == "Hello world.")
        #expect(keeper.kept.first?.cleanupModel == "test-model")
        #expect(keeper.kept.first?.failure == nil)
    }

    @Test func anInstructionThatWasNotCarriedOutIsKept() async {
        let controller = await makeController(polisher: FakePolisher(result: .failure(PolisherError.network)))

        await dictate(controller, writing: true)

        #expect(keeper.kept.map(\.failure) == [.notWritten])
        #expect(keeper.kept.map(\.text) == ["Hello world."])
    }

    @Test func cancellingDuringTranscriptionDeletesTheAudio() async {
        let gate = Gate()
        let transcriber = FakeTranscriber(gate: gate)
        let controller = await makeController(transcriber: transcriber)

        await controller.start()
        let stopping = Task { await controller.stop() }
        #expect(await eventually { await transcriber.transcribeCount == 1 })
        await controller.cancel()
        await gate.open()
        await stopping.value

        #expect(keeper.discarded == keeper.saved)
        #expect(keeper.saved.count == 1)
        #expect(keeper.kept.isEmpty)
    }

    @Test func cancellingWhileTheAudioIsSavedDeletesItToo() async {
        let gate = Gate()
        let transcriber = FakeTranscriber()
        let keeper = FakeRecordingKeeper(gate: gate)
        let controller = await makeController(transcriber: transcriber, keeper: keeper)

        await controller.start()
        let stopping = Task { await controller.stop() }
        #expect(await eventually { controller.state == .transcribing })
        await controller.cancel()
        await gate.open()
        await stopping.value

        #expect(keeper.saved.count == 1)
        #expect(keeper.discarded == keeper.saved)
        #expect(await transcriber.transcribeCount == 0)
    }

    @Test func aSpokenCorrectionIsNeverSaved() async {
        let controller = await makeController()

        await controller.listen { _ in }
        await controller.stop()

        #expect(keeper.saved.isEmpty)
    }

    @Test func theNameOfAQuickActionIsNotKept() async {
        let context = CapturedContext.make(selection: "Some text", clipboard: nil)
        let controller = await makeController(
            polisher: FakePolisher(), contextCapture: FakeContextCapture(context),
            settings: DictationSettings(context: ContextOptions(useSelection: true, useClipboard: false)))
        controller.onSpokenAction = { _, _ in true }

        await dictate(controller)

        #expect(keeper.saved.count == 1)
        #expect(keeper.discarded == keeper.saved)
        #expect(keeper.kept.isEmpty)
    }

    @Test func littleDiskSpaceIsMentionedOnceAndTheTextIsInserted() async {
        let inserter = FakeTextInserter()
        let controller = await makeController(
            inserter: inserter, keeper: FakeRecordingKeeper(result: .lowDiskSpace))

        await dictate(controller)
        #expect(controller.notice?.isEmpty == false)
        await dictate(controller)

        #expect(controller.notice == nil)
        #expect(inserter.inserted == ["Hello world.", "Hello world."])
    }

    @Test func audioThatCouldNotBeSavedDoesNotStopTheDictation() async {
        let inserter = FakeTextInserter()
        let controller = await makeController(inserter: inserter, keeper: FakeRecordingKeeper(result: .failed))

        await dictate(controller)

        #expect(inserter.inserted == ["Hello world."])
        #expect(controller.state == .idle)
    }

    // MARK: Processing again

    @Test func reprocessingUsesTheGivenModeAndInsertsNothing() async throws {
        let inserter = FakeTextInserter()
        let polisher = FakePolisher.cleaning(model: "test-model")
        let controller = await makeController(
            transcriber: FakeTranscriber(languages: ["en"]), inserter: inserter, polisher: polisher)

        let result = try await controller.reprocess([0.1], in: .email)

        #expect(
            result
                == ReprocessedDictation(
                    text: "Hello, world.", transcript: "Hello world.", modeID: "email", modeName: Mode.email.name,
                    cleanupModel: "test-model", speechModel: SpeechModel.default.id, language: "en"))
        #expect(polisher.requests.map(\.mode) == [.email])
        #expect(inserter.inserted.isEmpty)
        #expect(controller.state == .idle)
    }

    @Test func reprocessingInAModeWithoutCleanupGivesTheTranscript() async throws {
        let polisher = FakePolisher()
        let controller = await makeController(polisher: polisher)

        let result = try await controller.reprocess([0.1], in: .terminal)

        #expect(result.text == "Hello world.")
        #expect(result.cleanupModel == nil)
        #expect(polisher.requests.isEmpty)
    }

    @Test func reprocessingKeepsTheTranscriptWhenCleanupFails() async throws {
        let controller = await makeController(polisher: FakePolisher(result: .failure(PolisherError.invalidAPIKey)))

        let result = try await controller.reprocess([0.1], in: .email)

        #expect(result.text == "Hello world.")
        #expect(result.notice == PolisherError.invalidAPIKey.errorDescription)
    }

    @Test func reprocessingSilenceFails() async {
        let controller = await makeController(transcriber: FakeTranscriber(result: .success("")))

        await #expect(throws: DictationError.nothingRecognized) {
            try await controller.reprocess([0.1], in: .email)
        }
    }
}

extension FakePolisher {
    /// Cleans up every text to "Hello, world." and names `model`.
    fileprivate static func cleaning(model: String) -> FakePolisher {
        let polisher = FakePolisher(result: .success("Hello, world."))
        polisher.model = model
        return polisher
    }
}
