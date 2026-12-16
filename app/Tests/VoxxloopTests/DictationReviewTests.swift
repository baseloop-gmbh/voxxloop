import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct DictationReviewTests {
    private let inserter = FakeTextInserter()
    private let target = FakeSelectionTarget()

    private func makeController(showsChangesAtOnce: Bool = false) -> DictationReviewController {
        DictationReviewController(
            inserter: inserter, target: target, corrector: FakeDictationCorrector(isAvailable: false),
            spokenInput: FakeSpokenInput(), mode: { _ in .standard }, undoDelay: .zero,
            showsChangesAtOnce: { showsChangesAtOnce })
    }

    private func cleaned(insertion: TextInsertion? = .pasted, method: InsertionMethod = .paste) -> InsertedDictation {
        InsertedDictation(
            text: "Hello, world.", transcript: "um hello world", modeID: "default", modeName: "Default",
            insertion: insertion, method: method)
    }

    // MARK: Offering

    @Test func aCleanedUpDictationIsOffered() {
        let controller = makeController()
        controller.offer(cleaned())
        #expect(controller.state == .cleaned)
        #expect(controller.canExchange)
        #expect(controller.hasChanges)
        // Where it went is remembered, to tell whether the app is still in front.
        #expect(target.calls == ["remember"])
    }

    @Test func aDictationWithoutCleanupIsNotOffered() {
        let controller = makeController()
        controller.offer(InsertedDictation(text: "Hello world.", insertion: .pasted))
        #expect(controller.state == .idle)
        #expect(!controller.hasChanges)
    }

    @Test func aDictationThatCleanupLeftAsItWasIsSaidToBeUnchanged() {
        let controller = makeController(showsChangesAtOnce: true)
        controller.offer(InsertedDictation(text: "Hello world.", insertion: .pasted, cleanupApplied: true))
        #expect(controller.state == .unchanged)
        #expect(DictationReviewLabel.text(for: controller.state) == "Cleanup changed nothing")
        // Nothing to take back and nothing to show.
        #expect(!controller.hasChanges)
        #expect(!controller.showsChanges)
        #expect(DictationReviewLabel.buttons(for: .unchanged, canExchange: true).isEmpty)
        #expect(keys(for: .unchanged, canExchange: true, showsChanges: false).isEmpty)
    }

    @Test func withANoticeNothingIsSaidAboutAnUnchangedDictation() {
        let controller = makeController()
        controller.offer(
            InsertedDictation(text: "Hello world.", insertion: .pasted, cleanupApplied: true), quietly: true)
        #expect(controller.state == .idle)
    }

    @Test func theChangesOpenWithTheCapsuleWhenTheSettingSaysSo() {
        let controller = makeController(showsChangesAtOnce: true)
        controller.offer(cleaned())
        #expect(controller.state == .cleaned)
        #expect(controller.showsChanges)
        // Opened by itself, the card goes with the capsule.
        #expect(!controller.keepsChangesOpen)
    }

    @Test func withoutTheSettingTheChangesWaitForTheirButton() {
        let controller = makeController()
        controller.offer(cleaned())
        #expect(!controller.showsChanges)
    }

    @Test func aCardTheUserOpenedStaysUntilItIsClosed() {
        let controller = makeController(showsChangesAtOnce: true)
        controller.offer(cleaned())
        // Closed and opened again by hand.
        controller.toggleChanges()
        #expect(!controller.showsChanges)
        controller.toggleChanges()
        #expect(controller.showsChanges)
        #expect(controller.keepsChangesOpen)
    }

    @Test func takingCleanupBackClosesTheChanges() async {
        let controller = makeController(showsChangesAtOnce: true)
        controller.offer(cleaned())
        await controller.undo()
        #expect(controller.state == .spoken)
        #expect(!controller.showsChanges)
    }

    @Test func aWrittenTextIsNotOffered() {
        let controller = makeController()
        controller.offer(
            InsertedDictation(
                text: "Hallo Anna, ich komme später.", transcript: "Schreib Anna, dass ich später komme.",
                insertion: .pasted, isCleanup: false))
        #expect(controller.state == .idle)
        #expect(!controller.hasChanges)
    }

    @Test func theNextDictationEndsTheReviewOfTheOneBefore() {
        let controller = makeController()
        controller.offer(cleaned())
        controller.offer(InsertedDictation(text: "Next.", insertion: .pasted))
        #expect(controller.state == .idle)
        #expect(!controller.hasChanges)
    }

    @Test func aDictationWithANoticeIsRememberedWithoutOpeningTheOverlay() {
        let controller = makeController()
        controller.offer(cleaned(), quietly: true)
        #expect(controller.state == .idle)
        #expect(controller.hasChanges)
    }

    @Test func showingTheChangesIsOnUntilSwitchedOff() throws {
        let suite = "DictationReviewTests"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let settings = CleanupSettings(defaults: defaults)
        #expect(settings.showsChanges)
        settings.showsChanges = false
        #expect(!CleanupSettings(defaults: defaults).showsChanges)
        defaults.removePersistentDomain(forName: suite)
    }

    // MARK: Taking cleanup back

    @Test func undoPutsWhatWasSaidInPlaceOfAPastedText() async {
        let controller = makeController()
        controller.offer(cleaned())

        await controller.undo()

        #expect(target.calls == ["remember", "undo"])
        #expect(inserter.inserted == ["um hello world"])
        #expect(inserter.methods == [.paste])
        #expect(controller.state == .spoken)
    }

    @Test func redoPutsTheCleanedUpTextBack() async {
        let controller = makeController()
        controller.offer(cleaned())
        await controller.undo()

        await controller.redo()

        #expect(target.calls == ["remember", "undo", "undo"])
        #expect(inserter.inserted == ["um hello world", "Hello, world."])
        #expect(controller.state == .cleaned)
    }

    @Test func typedTextIsDeletedCharacterByCharacter() async {
        let controller = makeController()
        inserter.extraTypedCharacters = 1
        controller.offer(cleaned(insertion: .typed(characters: 14), method: .type))

        await controller.undo()

        #expect(target.deleted == [14])
        #expect(!target.calls.contains("undo"))
        #expect(inserter.inserted == ["um hello world"])
        #expect(inserter.methods == [.type])

        // What was typed for it, with its space, is what Redo deletes.
        await controller.redo()
        #expect(target.deleted == [14, 15])
        #expect(inserter.inserted == ["um hello world", "Hello, world."])
    }

    @Test(arguments: [TextInsertion?.none, .pastedInsteadOfTyped])
    func whereNothingCanBeTakenBackOnlyTheChangesAreOffered(_ insertion: TextInsertion?) async {
        let controller = makeController()
        controller.offer(cleaned(insertion: insertion))
        #expect(controller.state == .cleaned)
        #expect(!controller.canExchange)
        #expect(DictationReviewLabel.buttons(for: controller.state, canExchange: false) == [.changes])

        await controller.undo()

        #expect(controller.state == .cleaned)
        #expect(inserter.inserted.isEmpty)
    }

    @Test func everyExchangeReportsWhichTextIsInTheAppNow() async {
        let controller = makeController()
        var exchanged: [[String]] = []
        controller.onExchanged = { exchanged.append([$0, $1.text]) }
        controller.offer(cleaned())

        await controller.undo()
        await controller.redo()

        #expect(exchanged == [["Hello, world.", "um hello world"], ["um hello world", "Hello, world."]])
    }

    @Test func anExchangeThatDidNotHappenIsNotReported() async {
        let controller = makeController()
        var exchanged: [[String]] = []
        controller.onExchanged = { exchanged.append([$0, $1.text]) }
        target.isTargetFrontmost = false
        controller.offer(cleaned())

        await controller.undo()

        #expect(exchanged.isEmpty)
    }

    @Test func inAnotherAppNothingIsUndoneAndWhatWasSaidIsCopied() async {
        let controller = makeController()
        controller.offer(cleaned())
        target.isTargetFrontmost = false

        await controller.undo()

        #expect(!target.calls.contains("undo"))
        #expect(inserter.inserted.isEmpty)
        #expect(inserter.leftOnClipboard == ["um hello world"])
        #expect(
            controller.state
                == .notice("The text could not be taken back here. What you said is on the clipboard."))
    }

    @Test func anAppWithoutUndoDoesNotGetBothTexts() async {
        let controller = makeController()
        controller.offer(cleaned())
        target.keepsTextAfterUndo = true

        await controller.undo()

        #expect(inserter.inserted.isEmpty)
        #expect(inserter.leftOnClipboard == ["um hello world"])
        guard case .notice = controller.state else {
            Issue.record("Expected a notice, got \(controller.state)")
            return
        }
    }

    @Test func aFailedInsertionIsSaid() async {
        let failing = FakeTextInserter(error: TextInserterError.secureInput)
        let controller = DictationReviewController(
            inserter: failing, target: target, corrector: FakeDictationCorrector(isAvailable: false),
            spokenInput: FakeSpokenInput(), mode: { _ in .standard }, undoDelay: .zero)
        controller.offer(cleaned())

        await controller.undo()

        #expect(controller.state == .failed(TextInserterError.secureInput.errorDescription ?? ""))
    }

    @Test func undoAndRedoOnlyWorkFromTheirOwnState() async {
        let controller = makeController()
        await controller.undo()
        #expect(inserter.inserted.isEmpty)
        controller.offer(cleaned())
        await controller.redo()
        #expect(inserter.inserted.isEmpty)
        #expect(controller.state == .cleaned)
    }

    // MARK: Changes

    @Test func changesOpenAndClose() {
        let controller = makeController()
        controller.offer(cleaned())
        controller.toggleChanges()
        #expect(controller.showsChanges)
        controller.closeChanges()
        #expect(!controller.showsChanges)
        #expect(controller.state == .cleaned)
    }

    @Test func dismissingKeepsTheDictationForTheMenu() {
        let controller = makeController()
        controller.offer(cleaned())
        controller.dismiss()
        #expect(controller.state == .idle)
        #expect(controller.hasChanges)

        controller.showLast()

        #expect(controller.state == .shown)
        #expect(controller.showsChanges)
        #expect(controller.keepsChangesOpen)
        #expect(DictationReviewLabel.buttons(for: .shown, canExchange: controller.canExchange).isEmpty)
        // Closing the card closes the overlay: there is nothing else in it.
        controller.closeChanges()
        #expect(controller.state == .idle)
    }

    @Test func showingTheLastDictationDoesNothingWithoutOne() {
        let controller = makeController()
        controller.showLast()
        #expect(controller.state == .idle)
    }

    // MARK: Capsule and keys

    @Test(arguments: [
        (DictationReviewState.cleaned, "Cleaned up"),
        (.exchanging(for: .spoken), "Inserted as spoken"),
        (.spoken, "Inserted as spoken"),
        (.exchanging(for: .cleaned), "Cleaned up"),
        (.shown, "Last dictation"),
        (.notice("On the clipboard."), "On the clipboard."),
        (.failed("No."), "No."),
    ])
    func theCapsuleSaysWhichTextIsInTheApp(_ state: DictationReviewState, _ text: String) {
        #expect(DictationReviewLabel.text(for: state) == text)
    }

    @Test func nothingIsShownWhenIdle() {
        #expect(DictationReviewLabel.text(for: .idle) == nil)
    }

    @Test func theButtonsFollowTheState() {
        #expect(DictationReviewLabel.buttons(for: .cleaned, canExchange: true) == [.undo, .changes])
        #expect(DictationReviewLabel.buttons(for: .spoken, canExchange: true, canRedo: true) == [.redo])
        #expect(DictationReviewLabel.buttons(for: .exchanging(for: .spoken), canExchange: true).isEmpty)
        #expect(DictationReviewLabel.buttons(for: .notice("x"), canExchange: true).isEmpty)
    }

    @Test func theKeysAreThoseOfAQuickActionAndEscapeOnlyClosesTheCard() {
        #expect(
            keys(for: .cleaned, canExchange: true, showsChanges: false) == [.undo, .changes])
        #expect(
            keys(for: .cleaned, canExchange: true, showsChanges: true)
                == [.undo, .changes, .escape])
        #expect(keys(for: .cleaned, canExchange: false, showsChanges: false) == [.changes])
        #expect(keys(for: .spoken, canExchange: true, showsChanges: false) == [.redo])
        #expect(keys(for: .shown, canExchange: true, showsChanges: true) == [.escape])
        #expect(keys(for: .idle, canExchange: true, showsChanges: false).isEmpty)
        #expect(
            keys(for: .exchanging(for: .spoken), canExchange: true, showsChanges: false).isEmpty)
    }

    private func keys(for state: DictationReviewState, canExchange: Bool, showsChanges: Bool) -> Set<QuickActionKey> {
        let buttons = DictationReviewLabel.buttons(
            for: state, canExchange: canExchange, canRedo: state == .spoken)
        return DictationReviewLabel.keys(for: state, buttons: buttons, showsChanges: showsChanges)
    }

    // MARK: Whether an undo worked

    @Test func textStillBeforeTheCursorMeansTheUndoDidNothing() {
        #expect(SystemSelectionTarget.ends("Dear Anna, hello, world.", with: "Hello, world."))
        #expect(!SystemSelectionTarget.ends("Dear Anna,", with: "Hello, world."))
        // The end of a long text is enough.
        #expect(
            SystemSelectionTarget.ends("we will see next week.", with: "First this, and then we will see next week."))
        // A few characters say nothing: they may have been there before.
        #expect(!SystemSelectionTarget.ends("That is ok.", with: "ok."))
    }
}
