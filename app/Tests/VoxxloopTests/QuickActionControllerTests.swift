import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct QuickActionControllerTests {
    private struct Parts {
        let controller: QuickActionController
        let rewriter: FakeTextRewriter
        let inserter: FakeTextInserter
        let target: FakeSelectionTarget
        let speech: FakeSpokenInput
        let keys: FakeActionListKeys
    }

    private static let selection = CapturedContext(selection: "Teh text.", clipboard: nil, wasShortened: false)

    private func make(
        context: CapturedContext = QuickActionControllerTests.selection,
        rewriter: FakeTextRewriter = FakeTextRewriter(results: [.success("The text.")]),
        inserter: FakeTextInserter = FakeTextInserter(),
        mode: Mode = .standard,
        hasAccess: Bool = true,
        timeout: Duration = .seconds(5),
        holdDuration: Duration = .zero
    ) -> Parts {
        let target = FakeSelectionTarget()
        let speech = FakeSpokenInput()
        let keys = FakeActionListKeys()
        let controller = QuickActionController(
            store: QuickActionStore(file: nil, library: .sample),
            rewriter: rewriter,
            inserter: inserter,
            contextCapture: FakeContextCapture(context),
            target: target,
            modeResolver: FakeModeResolver(mode: mode),
            spokenInput: speech,
            listKeys: keys,
            vocabulary: { ["voxxloop"] },
            detectLanguage: { _, _ in "de" },
            hasAccess: { hasAccess },
            timeout: timeout,
            holdDuration: holdDuration,
            undoDelay: .zero
        )
        return Parts(
            controller: controller, rewriter: rewriter, inserter: inserter, target: target, speech: speech, keys: keys)
    }

    private func preview(_ action: QuickAction = .fixSpelling) -> QuickAction {
        var action = action
        action.apply = .preview
        return action
    }

    @Test func anAppThatMayNotBeReadIsNotCalledEmpty() async {
        let parts = make(
            context: CapturedContext(selection: nil, clipboard: nil, wasShortened: false), hasAccess: false)
        await parts.controller.openList()

        #expect(parts.controller.state == .failed(QuickActionError.noAccess.errorDescription ?? ""))
    }

    // MARK: The quick action key

    /// Opens the list the way holding the quick action key does.
    private func hold(_ parts: Parts) async {
        parts.controller.isQuickKeyDown = true
        await parts.controller.openList()
        parts.controller.keyUp()
    }

    @Test func pressAndLetGoRunsTheDefaultAction() async {
        let parts = make(holdDuration: .seconds(5))
        // The key is up again before the selection is read.
        await parts.controller.openList()

        #expect(parts.controller.state == .done(.replaced))
        #expect(parts.rewriter.requests.map(\.action.id) == ["fix-spelling"])
        #expect(parts.inserter.insertedVerbatim == ["The text."])
        #expect(parts.controller.listed.isEmpty)
        #expect(!parts.keys.isWatching)
    }

    @Test func lettingGoWithinTheHoldTimeRunsTheDefaultAction() async {
        let parts = make(holdDuration: .seconds(5))
        parts.controller.isQuickKeyDown = true
        let press = Task { await parts.controller.openList() }
        #expect(await eventually { parts.target.calls == ["remember"] })
        #expect(parts.controller.state == .idle)

        parts.controller.keyUp()
        await press.value

        #expect(parts.controller.state == .done(.replaced))
        #expect(parts.rewriter.requests.map(\.action.id) == ["fix-spelling"])
        #expect(!parts.keys.isWatching)
    }

    @Test func theListStaysOpenWhenTheKeyIsLetGo() async {
        let parts = make()
        await hold(parts)

        #expect(parts.controller.state == .choosing)
        #expect(parts.keys.isWatching)
        #expect(parts.rewriter.requests.isEmpty)
    }

    @Test func holdingOpensTheListWithTheDefaultHighlighted() async {
        let parts = make()
        await hold(parts)

        #expect(parts.controller.state == .choosing)
        #expect(parts.controller.listed.map(\.id) == ["translate", "fix-spelling", "shorten", "make-formal"])
        #expect(parts.controller.highlighted == 1)
        #expect(parts.keys.isWatching)
        // The selection is read, and nothing runs yet.
        #expect(parts.target.calls == ["remember"])
        #expect(parts.rewriter.requests.isEmpty)
    }

    @Test func theListFollowsTheOrderAndTheDefaultOfTheSettings() async {
        let parts = make()
        parts.controller.store.move(fromOffsets: [3], toOffset: 0)
        parts.controller.store.setDefault(id: "shorten")
        await hold(parts)

        #expect(parts.controller.listed.map(\.id) == ["make-formal", "translate", "fix-spelling", "shorten"])
        #expect(parts.controller.highlighted == 3)
    }

    @Test func theKeyAgainMovesTheHighlightOnAndWraps() async {
        let parts = make()
        await hold(parts)

        // The key again, while the list is open.
        await parts.controller.openList()
        #expect(parts.controller.highlighted == 2)
        await parts.controller.pressed(.next)
        #expect(parts.controller.highlighted == 3)
        await parts.controller.pressed(.next)
        #expect(parts.controller.highlighted == 0)
        await parts.controller.pressed(.previous)
        #expect(parts.controller.highlighted == 3)
        #expect(parts.controller.state == .choosing)
        #expect(parts.rewriter.requests.isEmpty)
    }

    @Test func returnRunsTheHighlightedAction() async {
        let parts = make()
        await hold(parts)
        await parts.controller.pressed(.next)
        await parts.controller.pressed(.run)

        #expect(parts.rewriter.requests.map(\.action.id) == ["shorten"])
        #expect(parts.rewriter.requests.first?.text == "Teh text.")
        #expect(parts.controller.state == .done(.replaced))
        // The keys belong to the app again.
        #expect(!parts.keys.isWatching)
        #expect(parts.controller.listed.isEmpty)
    }

    @Test func aDigitRunsTheActionAtThatPositionAtOnce() async {
        let parts = make()
        await hold(parts)
        // There is no ninth action: nothing happens.
        await parts.controller.pressed(.digit(9))
        #expect(parts.controller.state == .choosing)

        await parts.controller.pressed(.digit(4))
        #expect(parts.rewriter.requests.map(\.action.id) == ["make-formal"])
        #expect(parts.controller.state == .done(.replaced))
    }

    @Test func clickingAnEntryRunsIt() async {
        let parts = make()
        await hold(parts)
        await parts.controller.choose(0)

        #expect(parts.rewriter.requests.map(\.action.id) == ["translate"])
        #expect(!parts.keys.isWatching)
    }

    @Test func escapeClosesTheListAndChangesNothing() async {
        let parts = make()
        await hold(parts)
        await parts.controller.pressed(.escape)

        #expect(parts.controller.state == .idle)
        #expect(!parts.keys.isWatching)
        #expect(parts.rewriter.requests.isEmpty)
        #expect(parts.inserter.insertedVerbatim.isEmpty)
        // A late Return finds nothing to run.
        await parts.controller.pressed(.run)
        #expect(parts.rewriter.requests.isEmpty)
    }

    @Test func withNothingSelectedTheListDoesNotOpen() async {
        let parts = make(context: .empty)
        await hold(parts)

        #expect(parts.controller.state == .notice("Select some text first."))
        #expect(!parts.keys.isWatching)
        #expect(parts.controller.listed.isEmpty)
    }

    @Test func aDictationClosesTheList() async {
        let parts = make()
        await hold(parts)
        parts.controller.dictationStarted()

        #expect(parts.controller.state == .idle)
        #expect(!parts.keys.isWatching)
    }

    @Test func anActionsOwnShortcutClosesTheListAndRunsThatAction() async {
        let parts = make()
        await hold(parts)
        await parts.controller.run(id: "translate")

        #expect(parts.rewriter.requests.map(\.action.id) == ["translate"])
        #expect(!parts.keys.isWatching)
        #expect(parts.controller.listed.isEmpty)
    }

    @Test func theKeyDoesNothingWhileAnActionIsAtWork() async {
        let gate = Gate()
        let parts = make(rewriter: FakeTextRewriter(gate: gate))
        let running = Task { await parts.controller.run(.fixSpelling) }
        #expect(await eventually { parts.controller.state == .running })

        await hold(parts)
        #expect(parts.controller.state == .running)
        #expect(!parts.keys.isWatching)

        await gate.open()
        await running.value
        #expect(parts.rewriter.requests.count == 1)
    }

    // MARK: Directly

    @Test func anActionReplacesTheSelection() async {
        let parts = make()
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .done(.replaced))
        #expect(parts.inserter.insertedVerbatim == ["The text."])
        #expect(parts.inserter.preparedCount == 1)
        #expect(parts.target.calls == ["remember", "restore"])
        #expect(parts.rewriter.requests.first?.text == "Teh text.")
        #expect(parts.rewriter.requests.first?.vocabulary == ["voxxloop"])
        #expect(parts.controller.session?.appliedVersion?.text == "The text.")
    }

    @Test func theWhitespaceAroundTheSelectionStays() async {
        let context = CapturedContext.make(selection: "  Teh text.\n", clipboard: nil)
        let parts = make(context: context)
        await parts.controller.run(.fixSpelling)

        #expect(parts.rewriter.requests.first?.text == "Teh text.")
        #expect(parts.inserter.insertedVerbatim == ["  The text.\n"])
    }

    @Test func withNothingSelectedNothingRunsAndTheOverlaySaysSo() async {
        let parts = make(context: .empty)
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .notice("Select some text first."))
        #expect(parts.rewriter.requests.isEmpty)
        #expect(parts.inserter.insertedVerbatim.isEmpty)
    }

    @Test func aSelectionThatWasCutIsRefused() async {
        let context = CapturedContext(selection: "Cut", clipboard: nil, wasShortened: true)
        let parts = make(context: context)
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .failed(QuickActionError.selectionTooLong.errorDescription ?? ""))
        #expect(parts.rewriter.requests.isEmpty)
    }

    @Test(arguments: [
        (PolisherAvailability.disabled, QuickActionError.needsClaude),
        (.noAPIKey, .noAPIKey),
        (.blockedByLocalOnly, .blockedByLocalOnly),
        (.needsAPIBackend, .needsAPIBackend),
        (.appleIntelligenceUnavailable(.notEnabled), .needsAPIBackend),
        (.modelNotDownloaded, .modelNotDownloaded),
        (.downloading(0.4), .modelDownloading),
    ])
    func withoutAModelNothingIsRead(_ availability: PolisherAvailability, _ error: QuickActionError) async {
        let parts = make(rewriter: FakeTextRewriter(availability: availability))
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .failed(error.errorDescription ?? ""))
        #expect(parts.target.calls.isEmpty)
    }

    // MARK: On this Mac

    private func local(_ results: [Result<String, any Error>] = [.success("The text.")]) -> FakeTextRewriter {
        let rewriter = FakeTextRewriter(results: results)
        rewriter.backend = .localMLX
        return rewriter
    }

    @Test func theCapsuleSaysThatTheTextStaysOnThisMac() async {
        let gate = Gate()
        let rewriter = FakeTextRewriter(gate: gate)
        rewriter.backend = .localMLX
        let parts = make(rewriter: rewriter)
        let run = Task { await parts.controller.run(.fixSpelling) }
        #expect(await eventually { parts.controller.state == .running })

        #expect(
            QuickActionLabel.text(for: parts.controller.state, session: parts.controller.session)
                == "Fix spelling and grammar · On this Mac")
        await gate.open()
        await run.value
        #expect(parts.inserter.insertedVerbatim == ["Result"])
    }

    @Test func aCorrectionIsNotSpokenToTheModelOnThisMac() async {
        let parts = make(rewriter: local())
        await parts.controller.run(preview())

        #expect(parts.controller.state == .preview)
        #expect(!parts.controller.canRefine)
        // The dictation key dictates as always.
        #expect(!parts.controller.takesDictationKey)
        await parts.controller.refine()
        #expect(parts.controller.state == .preview)
        #expect(!parts.speech.isListening)
    }

    @Test func againAsksForAnotherVersion() async {
        let parts = make(rewriter: local([.success("One."), .success("Two.")]))
        await parts.controller.run(preview())
        await parts.controller.again()

        #expect(parts.rewriter.requests.map(\.isRepeat) == [false, true])
        #expect(parts.controller.session?.versions.map(\.text) == ["One.", "Two."])
    }

    @Test func aSelectionTooLongForThisMacSaysSo() async {
        let parts = make(rewriter: local([.failure(PolisherError.textTooLong)]))
        await parts.controller.run(.fixSpelling)

        #expect(
            parts.controller.state == .failed(QuickActionError.selectionTooLongForThisMac.errorDescription ?? ""))
        #expect(parts.inserter.insertedVerbatim.isEmpty)
    }

    @Test func aFailedRequestLeavesTheTextUnchanged() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.failure(PolisherError.network)]))
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .failed(QuickActionError.network.errorDescription ?? ""))
        #expect(parts.inserter.insertedVerbatim.isEmpty)
        #expect(parts.inserter.leftOnClipboard.isEmpty)
    }

    @Test func aRequestThatTakesTooLongFails() async {
        let parts = make(rewriter: FakeTextRewriter(delay: .seconds(5)), timeout: .milliseconds(30))
        await parts.controller.run(.fixSpelling)
        #expect(parts.controller.state == .failed(QuickActionError.timedOut.errorDescription ?? ""))
    }

    @Test func translateDetectsTheLanguageAndTranslatesIntoTheOther() async {
        let parts = make()
        await parts.controller.run(.translate)

        let direction = TranslationDirection(source: "de", target: "en", languages: ["de", "en"])
        #expect(parts.rewriter.requests.first?.direction == direction)
        #expect(parts.controller.session?.direction == direction)
        #expect(QuickActionLabel.text(for: .done(.replaced), session: parts.controller.session) == "Translated")
    }

    // MARK: Where the result goes

    @Test func insertAfterKeepsTheSelectionAndAddsTheResult() async {
        var action = QuickAction.translate
        action.output = .insertAfter
        let parts = make()
        await parts.controller.run(action)

        #expect(parts.controller.state == .done(.insertedAfter))
        #expect(parts.target.calls == ["remember", "restore", "end"])
        #expect(parts.inserter.insertedVerbatim == [" The text."])
    }

    @Test func afterSeveralLinesTheResultGetsItsOwnLine() {
        let session = QuickActionSession(action: .translate, original: "One.\nTwo.")
        #expect(
            QuickActionController.textAfterSelection("Eins.\nZwei.", session: session, multiline: false)
                == "\nEins.\nZwei.")
        let line = QuickActionSession(action: .translate, original: "One.")
        #expect(QuickActionController.textAfterSelection("Eins.", session: line, multiline: true) == "\nEins.")
        let paragraph = QuickActionSession(action: .translate, original: "One.", trailing: "\n")
        #expect(QuickActionController.textAfterSelection("Eins.", session: paragraph, multiline: true) == "Eins.\n")
    }

    @Test func copyToClipboardLeavesTheAppAlone() async {
        var action = QuickAction.translate
        action.output = .copyToClipboard
        let parts = make()
        await parts.controller.run(action)

        #expect(parts.controller.state == .done(.copied))
        #expect(parts.inserter.leftOnClipboard == ["The text."])
        #expect(parts.inserter.insertedVerbatim.isEmpty)
        #expect(QuickActionLabel.buttons(for: parts.controller.state) == [.again])
    }

    @Test func inATerminalTheResultGoesToTheClipboard() async {
        let parts = make(mode: .terminal)
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .done(.copied))
        #expect(parts.inserter.leftOnClipboard == ["The text."])
        #expect(parts.inserter.insertedVerbatim.isEmpty)
    }

    @Test func readOnlyTextIsNotReplacedAndTheResultIsCopied() async {
        let parts = make()
        parts.target.stillSelected = true
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .done(.copied))
        #expect(parts.inserter.leftOnClipboard == ["The text."])
    }

    @Test func onAWebPageNothingIsPastedAndTheResultIsCopied() async {
        let parts = make()
        parts.target.isReadOnly = true
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .done(.copied))
        #expect(parts.inserter.leftOnClipboard == ["The text."])
        #expect(parts.inserter.insertedVerbatim.isEmpty)
        // The page keeps its selection: no cursor is moved and nothing is selected again.
        #expect(parts.target.calls == ["remember"])
    }

    @Test func aSummaryOfAWebPageIsShownAndApplyCopiesIt() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.success("A summary.")]))
        parts.target.isReadOnly = true
        var summarise = QuickAction.summarise
        summarise.apply = .preview
        await parts.controller.run(summarise)

        #expect(parts.controller.state == .preview)
        #expect(parts.controller.appliesToClipboard)
        #expect(parts.inserter.leftOnClipboard.isEmpty)

        await parts.controller.apply()
        #expect(parts.controller.state == .done(.copied))
        #expect(parts.inserter.leftOnClipboard == ["A summary."])
        #expect(parts.inserter.insertedVerbatim.isEmpty)
    }

    @Test func aResultThatCannotGoBehindTheSelectionIsCopied() async {
        let parts = make()
        // The selection is still there after the cursor was sent behind it.
        parts.target.stillSelected = true
        await parts.controller.run(.summarise)

        #expect(parts.controller.state == .done(.copied))
        #expect(parts.inserter.leftOnClipboard == ["The text."])
        #expect(parts.inserter.insertedVerbatim.isEmpty)
    }

    @Test func applyInsertsWhereTextCanBeEdited() async {
        let parts = make()
        await parts.controller.run(preview())
        #expect(!parts.controller.appliesToClipboard)
    }

    @Test func ifAnotherAppCameToTheFrontTheResultIsCopied() async {
        let parts = make()
        parts.target.isTargetFrontmost = false
        await parts.controller.run(.fixSpelling)

        #expect(parts.controller.state == .done(.copied))
        #expect(parts.inserter.insertedVerbatim.isEmpty)
    }

    @Test func anInsertionErrorIsShown() async {
        let parts = make(inserter: FakeTextInserter(error: TextInserterError.secureInput))
        await parts.controller.run(.fixSpelling)
        #expect(parts.controller.state == .failed(TextInserterError.secureInput.errorDescription ?? ""))
    }

    // MARK: Undo, redo, again

    @Test func undoRestoresTheOriginalAndRedoPutsTheResultBack() async {
        let parts = make()
        await parts.controller.run(.fixSpelling)

        parts.controller.undo()
        #expect(parts.controller.state == .undone)
        #expect(QuickActionLabel.buttons(for: parts.controller.state) == [.redo])

        parts.controller.redo()
        #expect(parts.controller.state == .done(.replaced))
        #expect(parts.target.calls.suffix(2) == ["undo", "redo"])
    }

    @Test func undoThatCannotBeSentSaysSo() async {
        let parts = make()
        await parts.controller.run(.fixSpelling)
        parts.target.canUndo = false

        parts.controller.undo()
        #expect(parts.controller.state == .failed(QuickActionError.undoFailed.errorDescription ?? ""))
    }

    @Test func aCopiedResultHasNothingToUndo() async {
        let parts = make(mode: .terminal)
        await parts.controller.run(.fixSpelling)

        parts.controller.undo()
        #expect(parts.controller.state == .done(.copied))
        #expect(!parts.target.calls.contains("undo"))
    }

    @Test func againTakesTheChangeBackAndRunsOnTheOriginal() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.success("First."), .success("Second.")]))
        await parts.controller.run(.fixSpelling)
        await parts.controller.again()

        #expect(parts.controller.state == .done(.replaced))
        #expect(parts.target.calls == ["remember", "restore", "undo", "restore"])
        #expect(parts.rewriter.requests.map(\.text) == ["Teh text.", "Teh text."])
        #expect(parts.inserter.insertedVerbatim == ["First.", "Second."])
        #expect(parts.controller.session?.versions.map(\.origin) == [.action, .again])
    }

    @Test func anotherActionRunsOnTheOriginal() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.success("First."), .success("Short.")]))
        await parts.controller.run(.fixSpelling)
        await parts.controller.runOnOriginal(.shorten)

        #expect(parts.rewriter.requests.map(\.action.id) == ["fix-spelling", "shorten"])
        #expect(parts.rewriter.requests.last?.text == "Teh text.")
        #expect(parts.inserter.insertedVerbatim == ["First.", "Short."])
        #expect(parts.controller.session?.action.id == "shorten")
        #expect(parts.controller.otherActions.map(\.id) == ["translate", "fix-spelling", "make-formal"])
    }

    @Test func theActionThatRanLastIsAgainInTheMenu() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.success("First."), .success("Second.")]))
        await parts.controller.run(.fixSpelling)
        await parts.controller.runOnOriginal(.fixSpelling)

        #expect(parts.controller.session?.versions.map(\.origin) == [.action, .again])
        #expect(parts.inserter.insertedVerbatim == ["First.", "Second."])
    }

    @Test func changesOpenAndCloseAfterAReplacement() async {
        let parts = make()
        await parts.controller.run(.fixSpelling)

        parts.controller.toggleChanges()
        #expect(parts.controller.card == .changes)
        parts.controller.escape()
        #expect(parts.controller.card == nil)
        #expect(parts.controller.state == .done(.replaced))
        parts.controller.escape()
        #expect(parts.controller.state == .idle)
        #expect(parts.controller.session == nil)
    }

    // MARK: Preview first

    @Test func previewChangesNothingUntilApply() async {
        let parts = make()
        await parts.controller.run(preview())

        #expect(parts.controller.state == .preview)
        #expect(parts.inserter.insertedVerbatim.isEmpty)
        #expect(parts.controller.session?.current?.text == "The text.")
        #expect(parts.controller.canRefine)
        #expect(parts.controller.takesDictationKey)

        await parts.controller.apply()
        #expect(parts.controller.state == .done(.replaced))
        #expect(parts.inserter.insertedVerbatim == ["The text."])
        #expect(parts.target.calls == ["remember", "restore"])
    }

    @Test func discardLeavesTheTextUnchanged() async {
        let parts = make()
        await parts.controller.run(preview())
        parts.controller.discard()

        #expect(parts.controller.state == .idle)
        #expect(parts.controller.session == nil)
        #expect(parts.inserter.insertedVerbatim.isEmpty)
        #expect(parts.inserter.leftOnClipboard.isEmpty)
    }

    @Test func everyAttemptIsKeptAndTheVersionShownIsApplied() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.success("One."), .success("Two."), .success("Three.")]))
        await parts.controller.run(preview())
        await parts.controller.again()
        await parts.controller.runOnOriginal(.shorten)

        #expect(parts.controller.state == .preview)
        #expect(parts.controller.session?.versions.map(\.text) == ["One.", "Two.", "Three."])
        #expect(parts.controller.session?.shown == 2)
        #expect(!parts.target.calls.contains("undo"))

        parts.controller.show(version: 0)
        #expect(parts.controller.session?.action.id == "fix-spelling")
        await parts.controller.apply()
        #expect(parts.inserter.insertedVerbatim == ["One."])
        #expect(parts.controller.session?.appliedVersion?.id == 1)
    }

    @Test func aSpokenCorrectionRefinesTheVersionShown() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.success("Formal."), .success("Casual.")]))
        await parts.controller.run(preview())

        await parts.controller.refine()
        #expect(parts.controller.state == .listening)
        #expect(parts.speech.isListening)
        #expect(!parts.controller.takesDictationKey)

        // The same button, or the dictation key, ends the recording.
        await parts.controller.refine()
        #expect(parts.controller.state == .preview)
        let request = parts.rewriter.requests.last
        #expect(request?.text == "Teh text.")
        #expect(request?.previous == "Formal.")
        #expect(request?.correction == "more casual")
        #expect(parts.controller.session?.versions.last?.origin == .refinement("more casual"))
        #expect(parts.controller.session?.current?.text == "Casual.")

        await parts.controller.apply()
        #expect(parts.inserter.insertedVerbatim == ["Casual."])
        parts.controller.undo()
        #expect(parts.controller.state == .undone)
    }

    @Test func aCancelledCorrectionKeepsThePreview() async {
        let parts = make()
        await parts.controller.run(preview())
        await parts.controller.refine()
        await parts.speech.end(with: .cancelled)

        #expect(parts.controller.state == .preview)
        #expect(parts.controller.session?.versions.count == 1)
    }

    @Test func aCorrectionThatWasNotUnderstoodIsReportedInThePreview() async {
        let parts = make()
        await parts.controller.run(preview())
        await parts.controller.refine()
        await parts.speech.end(with: .failed("No speech was recognized."))

        #expect(parts.controller.state == .preview)
        #expect(QuickActionLabel.text(for: .preview, session: parts.controller.session) == "No speech was recognized.")
    }

    @Test func aFailedAttemptInThePreviewKeepsTheVersions() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.success("One."), .failure(PolisherError.overloaded)]))
        await parts.controller.run(preview())
        await parts.controller.again()

        #expect(parts.controller.state == .preview)
        #expect(parts.controller.session?.versions.count == 1)
        #expect(parts.controller.session?.message == QuickActionError.overloaded.errorDescription)
    }

    // MARK: Cancelling and taking over

    @Test func escapeStopsARunningRequestAndNothingIsInserted() async {
        let gate = Gate()
        let parts = make(rewriter: FakeTextRewriter(gate: gate))
        let run = Task { await parts.controller.run(.fixSpelling) }
        #expect(await eventually { parts.controller.state == .running })

        parts.controller.escape()
        #expect(parts.controller.state == .idle)
        await gate.open()
        await run.value

        #expect(parts.controller.state == .idle)
        #expect(parts.inserter.insertedVerbatim.isEmpty)
    }

    @Test func aSecondShortcutWhileOneRunsIsIgnored() async {
        let gate = Gate()
        let parts = make(rewriter: FakeTextRewriter(gate: gate))
        let run = Task { await parts.controller.run(.fixSpelling) }
        #expect(await eventually { parts.controller.state == .running })

        await parts.controller.run(.shorten)
        await gate.open()
        await run.value

        #expect(parts.rewriter.requests.map(\.action.id) == ["fix-spelling"])
        #expect(parts.controller.state == .done(.replaced))
    }

    @Test func aNewActionClosesAnOpenPreviewWithoutChangingText() async {
        let parts = make(rewriter: FakeTextRewriter(results: [.success("One."), .success("Two.")]))
        await parts.controller.run(preview())
        await parts.controller.run(.shorten)

        #expect(parts.controller.state == .done(.replaced))
        #expect(parts.inserter.insertedVerbatim == ["Two."])
        #expect(parts.controller.session?.versions.count == 1)
    }

    @Test func aDictationTakesTheOverlay() async {
        let parts = make()
        await parts.controller.run(.fixSpelling)
        parts.controller.dictationStarted()
        #expect(parts.controller.state == .idle)
    }

    @Test func aSelectionReadByADictationIsNotReadAgain() async {
        let parts = make(context: .empty)
        let spoken = CapturedContext(selection: "Spoken about.", clipboard: nil, wasShortened: false)
        let action = parts.controller.action(spoken: "Shorten.")
        #expect(action?.id == "shorten")
        await parts.controller.run(action ?? .shorten, captured: spoken)

        #expect(parts.rewriter.requests.first?.text == "Spoken about.")
        #expect(parts.controller.state == .done(.replaced))
    }

    @Test func aDeletedActionDoesNotRun() async {
        let parts = make()
        parts.controller.store.delete(id: "shorten")
        await parts.controller.run(id: "shorten")
        #expect(parts.controller.state == .idle)
    }
}
