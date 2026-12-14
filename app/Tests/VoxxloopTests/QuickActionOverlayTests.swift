import Carbon.HIToolbox
import CoreGraphics
import KeyboardShortcuts
import Testing

@testable import Voxxloop

@MainActor
struct QuickActionOverlayTests {
    private func session(_ action: QuickAction = .translate, versions: Int = 1) -> QuickActionSession {
        var session = QuickActionSession(
            action: action,
            direction: action.isTranslation
                ? TranslationDirection(source: "de", target: "en", languages: ["de", "en"]) : nil,
            original: "Original")
        for id in 1...max(versions, 1) {
            session.versions.append(
                QuickActionVersion(
                    id: id, action: action, direction: session.direction, origin: id == 1 ? .action : .again,
                    text: "Result \(id)"))
        }
        session.shown = session.versions.count - 1
        session.applied = session.shown
        return session
    }

    // MARK: Capsule

    @Test func whileRunningTheCapsuleSaysWhatRunsAndWhere() {
        #expect(
            QuickActionLabel.text(for: .running, session: session()) == "Translate · Deutsch → English · Anthropic API")
        #expect(
            QuickActionLabel.text(for: .running, session: session(.fixSpelling))
                == "Fix spelling and grammar · Anthropic API")
    }

    @Test(arguments: [
        (QuickActionState.done(.replaced), "Translated"),
        (.done(.insertedAfter), "Inserted after the selection"),
        (.done(.copied), "Translation copied · ⌘V to paste"),
        (.undone, "Original text restored"),
        (.preview, "Preview · Nothing changed yet"),
        (.listening, "Refine · Say what to change"),
        (.notice("Select some text first."), "Select some text first."),
        (.failed("No connection."), "No connection."),
    ])
    func theCapsuleSaysWhatHappened(_ state: QuickActionState, _ text: String) {
        #expect(QuickActionLabel.text(for: state, session: session()) == text)
    }

    @Test func otherActionsSayThatTextWasReplaced() {
        #expect(QuickActionLabel.text(for: .done(.replaced), session: session(.shorten)) == "Text replaced")
        #expect(QuickActionLabel.text(for: .done(.copied), session: session(.shorten)) == "Result copied · ⌘V to paste")
    }

    @Test func severalVersionsAreCounted() {
        #expect(QuickActionLabel.text(for: .preview, session: session(versions: 3)) == "3 versions · Anthropic API")
    }

    @Test func nothingIsShownWhenIdle() {
        #expect(QuickActionLabel.text(for: .idle, session: nil) == nil)
    }

    @Test(arguments: [
        (QuickActionState.done(.replaced), [QuickActionButton.undo, .again, .changes]),
        (.done(.insertedAfter), [.undo, .again]),
        (.done(.copied), [.again]),
        (.undone, [.redo]),
        (.running, []),
        (.preview, []),
        (.failed("x"), []),
    ])
    func theButtonsFollowTheState(_ state: QuickActionState, _ buttons: [QuickActionButton]) {
        #expect(QuickActionLabel.buttons(for: state) == buttons)
    }

    @Test func versionsAreNamedOnTheirChips() {
        let action = QuickAction.translate
        func version(_ id: Int, _ origin: QuickActionVersion.Origin) -> QuickActionVersion {
            QuickActionVersion(id: id, action: action, direction: nil, origin: origin, text: "")
        }
        #expect(QuickActionLabel.chip(for: version(1, .action)) == "1 Translate")
        #expect(QuickActionLabel.chip(for: version(2, .again)) == "2 Again")
        #expect(QuickActionLabel.chip(for: version(3, .refinement("lockerer"))) == "3 Refine: lockerer")
        let long = QuickActionLabel.chip(for: version(4, .refinement(String(repeating: "word ", count: 20))))
        #expect(long.hasSuffix("…"))
        #expect(long.count < 40)
    }

    // MARK: Glow and keys

    @Test(arguments: [
        (QuickActionState.idle, OverlayPhase.hidden),
        (.choosing, .hidden),
        (.running, .processing),
        (.inserting, .processing),
        (.preview, .hidden),
        (.listening, .hidden),
        (.done(.replaced), .hidden),
        (.notice("x"), .hidden),
        (.failed("x"), .failed),
    ])
    func theGlowFollowsTheQuickAction(_ state: QuickActionState, _ phase: OverlayPhase) {
        #expect(OverlayPhase(state) == phase)
    }

    @Test func aDictationThatEndedEarlierIsNotShownAgainForAQuickAction() {
        // Failed just now: the message is shown.
        #expect(OverlayPresenter.dictationToShow(.failed("x"), after: .recording) == .failed("x"))
        // Still failed when a quick action changes something: nothing of the dictation.
        #expect(OverlayPresenter.dictationToShow(.failed("x"), after: .failed("x")) == .idle)
        #expect(OverlayPresenter.dictationToShow(.cancelled, after: .cancelled) == .idle)
        // A running dictation is shown whatever else changes.
        #expect(OverlayPresenter.dictationToShow(.recording, after: .recording) == .recording)
        #expect(OverlayPresenter.dictationToShow(.idle, after: .inserting) == .idle)
    }

    @Test func escapeIsTakenOnlyWhileThereIsSomethingToStopOrClose() {
        #expect(QuickActionKey.keys(for: .running, card: nil) == [.escape])
        #expect(QuickActionKey.keys(for: .preview, card: nil) == [.apply, .again, .escape])
        #expect(QuickActionKey.keys(for: .done(.replaced), card: nil) == [.undo, .again, .changes])
        #expect(QuickActionKey.keys(for: .done(.replaced), card: .changes).contains(.escape))
        #expect(QuickActionKey.keys(for: .undone, card: nil) == [.redo, .again])
        #expect(QuickActionKey.keys(for: .idle, card: nil).isEmpty)
        // The dictation's own Escape ends the recording.
        #expect(QuickActionKey.keys(for: .listening, card: nil).isEmpty)
        // The list has its own keys, which depend on what is held.
        #expect(QuickActionKey.keys(for: .choosing, card: nil).isEmpty)
    }

    // MARK: The action list

    @Test func theListSaysHowToRunAndHowToClose() {
        #expect(QuickActionLabel.text(for: .choosing, session: nil) == "Release to run · Esc to close")
        #expect(QuickActionLabel.buttons(for: .choosing).isEmpty)
    }

    @Test func theQuickActionKeyMovesThroughTheListAndShiftMovesBack() {
        #expect(ActionListKey(keyCode: kVK_ANSI_A, shift: false, quickKey: kVK_ANSI_A) == .next)
        #expect(ActionListKey(keyCode: kVK_ANSI_A, shift: true, quickKey: kVK_ANSI_A) == .previous)
        #expect(ActionListKey(keyCode: kVK_DownArrow, shift: false, quickKey: kVK_ANSI_A) == .next)
        #expect(ActionListKey(keyCode: kVK_UpArrow, shift: false, quickKey: kVK_ANSI_A) == .previous)
        #expect(ActionListKey(keyCode: kVK_Escape, shift: false, quickKey: kVK_ANSI_A) == .escape)
    }

    @Test func digitsFromOneToNineRunAnAction() {
        let row = [
            kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8,
            kVK_ANSI_9,
        ]
        for (index, code) in row.enumerated() {
            #expect(ActionListKey(keyCode: code, shift: false, quickKey: kVK_ANSI_A) == .digit(index + 1))
        }
        #expect(ActionListKey(keyCode: kVK_ANSI_Keypad3, shift: false, quickKey: kVK_ANSI_A) == .digit(3))
        #expect(ActionListKey(keyCode: kVK_ANSI_0, shift: false, quickKey: kVK_ANSI_A) == nil)
    }

    @Test func everyOtherKeyGoesOnToTheApp() {
        for code in [kVK_ANSI_B, kVK_Return, kVK_Space, kVK_Tab, kVK_LeftArrow, kVK_Delete] {
            #expect(ActionListKey(keyCode: code, shift: false, quickKey: kVK_ANSI_A) == nil)
        }
    }

    @Test func theModifiersOfTheKeyAreWatchedAsTheTapSeesThem() {
        #expect(SystemActionListKeys.eventFlags(for: [.control, .option]) == [.maskControl, .maskAlternate])
        #expect(SystemActionListKeys.eventFlags(for: [.command, .shift]) == [.maskCommand, .maskShift])
        #expect(SystemActionListKeys.eventFlags(for: []).isEmpty)
    }

    @Test func theQuickActionKeyStartsAsControlOptionA() {
        #expect(KeyboardShortcuts.Name.quickActions.initialShortcut == .init(.a, modifiers: [.control, .option]))
        #expect(!QuickActionKey.isReserved(.init(.a, modifiers: [.control, .option])))
    }

    @Test func theOverlayKeysAreAllDifferentAndReserved() {
        let shortcuts = QuickActionKey.allCases.map(\.shortcut)
        #expect(Set(shortcuts).count == shortcuts.count)
        #expect(shortcuts.allSatisfy(QuickActionKey.isReserved))
        #expect(!QuickActionKey.isReserved(ActionShortcut.translateDefault.shortcut))
    }

    @Test func sayingAnActionIsOfferedWhileRecordingWithASelection() {
        let context = CapturedContext(selection: "Selected", clipboard: nil, wasShortened: false)
        #expect(
            OverlayLabel.text(for: .recording, mode: .standard, context: context, offersActions: true)
                == "Context: 8 characters · Say an action")
        #expect(
            OverlayLabel.text(for: .transcribing, mode: .standard, context: context, offersActions: true)
                == "Context: 8 characters")
        #expect(
            OverlayLabel.text(for: .recording, mode: .standard, context: context, writing: true, offersActions: true)
                == "Write · Context: 8 characters")
        let clipboard = CapturedContext(selection: nil, clipboard: "Copied", wasShortened: false)
        #expect(
            OverlayLabel.text(for: .recording, mode: .standard, context: clipboard, offersActions: true)
                == "Context: 6 characters")
    }

    // MARK: Placement

    private static let screen = CGRect(x: 0, y: 0, width: 1_440, height: 900)
    private static let size = CGSize(width: 400, height: 60)

    @Test func theOverlaySitsAtTheBottomCentre() {
        let rect = QuickActionPresenter.placement(
            size: Self.size, screen: Self.screen, visible: Self.screen, field: nil)
        #expect(rect.midX == 720)
        // The capsule itself, inside the room for its shadow, sits where the label sits.
        #expect(rect.minY + QuickActionOverlayView.padding == QuickActionPresenter.bottomMargin)
    }

    @Test func itMovesAboveATextFieldItWouldCover() {
        let field = CGRect(x: 300, y: 20, width: 800, height: 60)
        let rect = QuickActionPresenter.placement(
            size: Self.size, screen: Self.screen, visible: Self.screen, field: field)
        let content = rect.insetBy(dx: QuickActionOverlayView.padding, dy: QuickActionOverlayView.padding)
        #expect(!content.intersects(field))
        #expect(content.minY == field.maxY + 8)
    }

    @Test func aFieldElsewhereLeavesItAtTheBottom() {
        let field = CGRect(x: 300, y: 400, width: 800, height: 60)
        let rect = QuickActionPresenter.placement(
            size: Self.size, screen: Self.screen, visible: Self.screen, field: field)
        #expect(rect.minY + QuickActionOverlayView.padding == QuickActionPresenter.bottomMargin)
    }

    @Test func aFieldThatFillsTheScreenCannotBeKeptClear() {
        let field = CGRect(x: 0, y: 0, width: 1_440, height: 800)
        let rect = QuickActionPresenter.placement(
            size: Self.size, screen: Self.screen, visible: Self.screen, field: field)
        #expect(rect.minY + QuickActionOverlayView.padding == QuickActionPresenter.bottomMargin)
    }
}
