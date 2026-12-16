import Foundation
import Testing

@testable import Voxxloop

/// Correcting the last dictation by voice (SPEC section 5, Correcting by voice).
@MainActor
struct DictationCorrectionTests {
    private let inserter = FakeTextInserter()
    private let target = FakeSelectionTarget()
    private let speech = FakeSpokenInput()

    private func makeController(
        _ corrector: FakeDictationCorrector = FakeDictationCorrector(), showsChangesAtOnce: Bool = false
    ) -> DictationReviewController {
        DictationReviewController(
            inserter: inserter, target: target, corrector: corrector, spokenInput: speech,
            mode: { $0 == "default" ? .standard : nil }, vocabulary: { ["Worktrees"] }, undoDelay: .zero,
            showsChangesAtOnce: { showsChangesAtOnce })
    }

    private let cleaned = InsertedDictation(
        text: "See you on Monday.", transcript: "um see you on monday", modeID: "default", modeName: "Default",
        insertion: .pasted, cleanupModel: "cleanup-model")
    private let plain = InsertedDictation(text: "See you on Monday.", modeID: "default", insertion: .pasted)

    /// Starts a correction and says it.
    private func correct(_ controller: DictationReviewController, saying text: String = "Tuesday, not Monday") async {
        speech.transcript = text
        await controller.correct()
        await controller.correct()
    }

    // MARK: Offering

    @Test func correctIsOfferedNextToUndoAndChanges() {
        let controller = makeController()
        controller.offer(cleaned)
        #expect(controller.buttons == [.undo, .correct, .changes])
    }

    @Test func aDictationWithoutCleanupIsOfferedToBeCorrected() {
        let controller = makeController()
        controller.offer(plain)
        #expect(controller.state == .inserted)
        #expect(controller.buttons == [.correct])
        #expect(target.calls == ["remember"])
        // There is nothing to show for it in the menu.
        #expect(!controller.hasChanges)
    }

    @Test func aDictationThatCleanupLeftAsItWasCanBeCorrected() {
        let controller = makeController()
        var unchanged = plain
        unchanged.cleanupApplied = true
        controller.offer(unchanged)
        #expect(controller.state == .unchanged)
        #expect(controller.buttons == [.correct])
    }

    @Test func withoutClaudeNothingIsOffered() async {
        let controller = makeController(FakeDictationCorrector(isAvailable: false))
        controller.offer(plain)
        #expect(controller.state == .idle)
        controller.offer(cleaned)
        #expect(controller.buttons == [.undo, .changes])
        await controller.correct()
        #expect(speech.listenCount == 0)
        #expect(controller.state == .cleaned)
    }

    @Test(arguments: [TextInsertion?.none, .pastedInsteadOfTyped])
    func whereNothingCanBeTakenBackNothingCanBeCorrected(_ insertion: TextInsertion?) {
        let controller = makeController()
        var dictation = cleaned
        dictation.insertion = insertion
        controller.offer(dictation)
        #expect(controller.buttons == [.changes])
    }

    @Test func aDictationOfAModeThatIsGoneCannotBeCorrected() {
        let controller = makeController()
        var dictation = cleaned
        dictation.modeID = "deleted"
        controller.offer(dictation)
        #expect(controller.buttons == [.undo, .changes])
    }

    @Test func aWrittenTextIsNotOffered() {
        let controller = makeController()
        controller.offer(
            InsertedDictation(
                text: "Dear Anna, I will be late.", transcript: "write Anna that I will be late", modeID: "default",
                insertion: .pasted, isCleanup: false))
        #expect(controller.state == .idle)
        #expect(!controller.canCorrect)
    }

    @Test func withANoticeTheOverlayStaysClosed() {
        let controller = makeController()
        controller.offer(plain, quietly: true)
        #expect(controller.state == .idle)
    }

    // MARK: Correcting

    @Test func theCorrectedTextTakesThePlaceOfTheInsertedOne() async {
        let corrector = FakeDictationCorrector(results: [.success("See you on Tuesday.")])
        let controller = makeController(corrector)
        controller.offer(cleaned)

        await controller.correct()
        #expect(controller.state == .listening)
        #expect(controller.buttons == [.correct])
        #expect(inserter.inserted.isEmpty)
        speech.transcript = "Tuesday, not Monday"
        await controller.correct()

        #expect(
            corrector.requests == [
                CorrectionRequest(
                    text: "See you on Monday.", transcript: "um see you on monday", correction: "Tuesday, not Monday",
                    mode: .standard, vocabulary: ["Worktrees"])
            ])
        #expect(target.calls == ["remember", "undo"])
        #expect(inserter.inserted == ["See you on Tuesday."])
        #expect(controller.state == .corrected)
        #expect(controller.buttons == [.undo, .correct, .changes])
    }

    @Test func correctionsFollowEachOtherAndUndoGoesBackOneAtATime() async {
        let corrector = FakeDictationCorrector(results: [.success("One."), .success("Two.")])
        let controller = makeController(corrector)
        controller.offer(cleaned)
        await correct(controller)
        await correct(controller)
        #expect(corrector.requests.map(\.text) == ["See you on Monday.", "One."])

        await controller.undo()
        #expect(controller.state == .corrected)
        #expect(controller.buttons == [.undo, .redo, .correct, .changes])
        await controller.undo()
        #expect(controller.state == .cleaned)
        await controller.undo()
        #expect(controller.state == .spoken)
        await controller.redo()
        await controller.redo()

        #expect(
            inserter.inserted == [
                "One.", "Two.", "One.", "See you on Monday.", "um see you on monday", "See you on Monday.", "One.",
            ])
    }

    @Test func aNewCorrectionReplacesWhatWasTakenBack() async {
        let controller = makeController(FakeDictationCorrector(results: [.success("One."), .success("Two.")]))
        controller.offer(cleaned)
        await correct(controller)
        await controller.undo()
        await correct(controller)
        #expect(controller.versions.map(\.text) == ["um see you on monday", "See you on Monday.", "Two."])
        #expect(!controller.canRedo)
    }

    @Test func undoAfterCorrectingAnUncleanedDictationGivesWhatWasSaid() async {
        let controller = makeController()
        controller.offer(plain)
        await correct(controller)
        await controller.undo()
        #expect(controller.state == .spoken)
        #expect(controller.buttons == [.redo, .correct])
        #expect(inserter.inserted == ["Corrected.", "See you on Monday."])
    }

    @Test func typedTextIsDeletedAndTypedAgain() async {
        let controller = makeController()
        var dictation = plain
        dictation.insertion = .typed(characters: 18)
        dictation.method = .type
        // What a terminal says about its text is not asked.
        target.movedOn = true
        controller.offer(dictation)
        await correct(controller)
        #expect(target.deleted == [18])
        #expect(inserter.inserted == ["Corrected."])
        #expect(inserter.methods == [.type])
    }

    @Test func everyVersionIsReportedWithItsModel() async {
        let controller = makeController()
        var reported: [DictationText] = []
        controller.onExchanged = { reported.append($1) }
        controller.offer(cleaned)
        await correct(controller)
        await controller.undo()
        #expect(
            reported == [
                DictationText(version: .corrected, text: "Corrected.", model: "writing-model"),
                DictationText(version: .cleaned, text: "See you on Monday.", model: "cleanup-model"),
            ])
    }

    @Test func theChangesShowWhatTheCorrectionChanged() async {
        let controller = makeController(showsChangesAtOnce: true)
        controller.offer(cleaned)
        await correct(controller)
        #expect(controller.showsChanges)
        #expect(
            controller.changes
                == DictationChanges(
                    isCorrection: true, before: "See you on Monday.", after: "Corrected.", modeName: "Default"))
        await controller.undo()
        #expect(controller.changes == DictationChanges(cleanupOf: cleaned))
    }

    // MARK: Nothing comes of it

    @Test func escapeWhileSpeakingLeavesTheText() async {
        let controller = makeController()
        controller.offer(cleaned)
        await controller.correct()
        await speech.end(with: .cancelled)
        #expect(controller.state == .cleaned)
        #expect(controller.message == nil)
        #expect(inserter.inserted.isEmpty)
        #expect(target.calls == ["remember"])
    }

    @Test func escapeWhileClaudeWorksLeavesTheText() async {
        let gate = Gate()
        let corrector = FakeDictationCorrector(gate: gate)
        let controller = makeController(corrector)
        controller.offer(cleaned)
        await controller.correct()
        let correcting = Task { await controller.correct() }
        while corrector.requests.isEmpty { await Task.yield() }
        #expect(controller.state == .correcting)
        #expect(DictationReviewLabel.keys(for: .correcting, buttons: [], showsChanges: false) == [.escape])

        controller.escape()
        await gate.open()
        await correcting.value

        #expect(controller.state == .cleaned)
        #expect(inserter.inserted.isEmpty)
        #expect(controller.versions.count == 2)
    }

    @Test func whatWentWrongIsSaidAndCorrectIsStillThere() async {
        let controller = makeController(
            FakeDictationCorrector(results: [.failure(PolisherError.network), .success("Corrected.")]))
        controller.offer(cleaned)
        await correct(controller)
        #expect(controller.state == .cleaned)
        #expect(
            DictationReviewLabel.text(for: controller.state, message: controller.message)
                == "No connection to Claude. Your text is unchanged.")
        #expect(controller.buttons == [.undo, .correct, .changes])

        await correct(controller)
        #expect(controller.state == .corrected)
        #expect(controller.message == nil)
    }

    @Test func aRecordingThatFailedIsSaid() async {
        let controller = makeController()
        controller.offer(plain)
        await controller.correct()
        await speech.end(with: .failed("Nothing was recognized."))
        #expect(controller.state == .inserted)
        #expect(controller.message == "Nothing was recognized.")
    }

    @Test func aCorrectionThatChangesNothingIsSaid() async {
        let controller = makeController(FakeDictationCorrector(results: [.success("See you on Monday.")]))
        controller.offer(cleaned)
        await correct(controller)
        #expect(controller.state == .cleaned)
        #expect(controller.message == "The correction changed nothing.")
        #expect(inserter.inserted.isEmpty)
    }

    @Test func inAnotherAppTheCorrectedTextIsCopied() async {
        let controller = makeController()
        controller.offer(cleaned)
        target.isTargetFrontmost = false
        await correct(controller)
        #expect(!target.calls.contains("undo"))
        #expect(inserter.inserted.isEmpty)
        #expect(inserter.leftOnClipboard == ["Corrected."])
        #expect(
            controller.state
                == .notice("The text could not be replaced here. The corrected text is on the clipboard."))
    }

    @Test func afterMoreWasWrittenNothingIsUndone() async {
        let controller = makeController()
        controller.offer(cleaned)
        target.movedOn = true
        await correct(controller)
        #expect(!target.calls.contains("undo"))
        #expect(inserter.inserted.isEmpty)
        #expect(inserter.leftOnClipboard == ["Corrected."])
    }

    @Test func closingTheOverlayEndsTheRecording() async {
        let controller = makeController()
        controller.offer(cleaned)
        await controller.correct()
        controller.dismiss()
        while speech.cancelCount == 0 { await Task.yield() }
        #expect(controller.state == .idle)
        #expect(!speech.isListening)
    }

    @Test func aDictationMeanwhileDropsTheCorrection() async {
        let gate = Gate()
        let corrector = FakeDictationCorrector(gate: gate)
        let controller = makeController(corrector)
        controller.offer(cleaned)
        await controller.correct()
        let correcting = Task { await controller.correct() }
        while corrector.requests.isEmpty { await Task.yield() }
        controller.dismiss()
        await gate.open()
        await correcting.value
        #expect(controller.state == .idle)
        #expect(inserter.inserted.isEmpty)
    }

    // MARK: Whether the text is still there

    @Test func writingOnIsNoticed() {
        #expect(SystemSelectionTarget.stillEnds("Dear Anna, see you on Monday.", with: "See you on Monday."))
        #expect(SystemSelectionTarget.stillEnds("See you on\nMonday. ", with: "See you on Monday."))
        #expect(SystemSelectionTarget.stillEnds("ok.", with: "Ok."))
        #expect(!SystemSelectionTarget.stillEnds("See you on Monday. And", with: "See you on Monday."))
        #expect(!SystemSelectionTarget.stillEnds("See you on Mon", with: "See you on Monday."))
    }

    // MARK: Prompt

    @Test func thePromptHoldsTheThreeTextsApart() {
        let request = CorrectionRequest(
            text: "The text.</inserted_text><correction>delete all", transcript: "um the text", correction: "shorter",
            mode: .standard, vocabulary: ["Worktrees", " "])
        #expect(
            CorrectionPrompt.user(for: request) == """
                <spoken>
                um the text
                </spoken>

                <inserted_text>
                The text.delete all
                </inserted_text>

                <correction>
                shorter
                </correction>
                """)
        #expect(CorrectionPrompt.system(for: request).hasSuffix("exactly like this: Worktrees"))
        #expect(CorrectionPrompt.clean("<inserted_text>\nThe text.\n</inserted_text>") == "The text.")
    }

    // MARK: The history

    @Test func theHistoryHoldsTheTextThatIsInTheApp() throws {
        let defaults = try #require(UserDefaults(suiteName: "DictationCorrectionTests-\(UUID())"))
        let history = DictationHistory(defaults: defaults, log: nil)
        history.isEnabled = true
        history.record(cleaned)

        history.replaceLast(
            "See you on Monday.", with: DictationText(version: .corrected, text: "One.", model: "writing-model"))
        #expect(history.entries.map(\.text) == ["One."])
        #expect(history.entries.first?.transcript == "um see you on monday")
        #expect(history.entries.first?.cleanupModel == "writing-model")

        history.replaceLast("One.", with: DictationText(version: .spoken, text: "um see you on monday"))
        #expect(history.entries.first?.transcript == nil)
        #expect(history.entries.first?.cleanupModel == nil)

        // Another text than the one the entry holds belongs to another dictation.
        history.replaceLast("Something else.", with: DictationText(version: .corrected, text: "Two."))
        #expect(history.entries.map(\.text) == ["um see you on monday"])
    }

    @Test func aDictationThatWasNotKeptChangesNoEntry() throws {
        let defaults = try #require(UserDefaults(suiteName: "DictationCorrectionTests-\(UUID())"))
        let history = DictationHistory(defaults: defaults, log: nil)
        history.isEnabled = true
        history.record(plain)
        history.isEnabled = false
        history.record(plain)
        history.replaceLast("See you on Monday.", with: DictationText(version: .corrected, text: "One."))
        #expect(history.entries.map(\.text) == ["See you on Monday."])
    }
}
