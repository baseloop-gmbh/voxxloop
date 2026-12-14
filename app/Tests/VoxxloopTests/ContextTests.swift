import AppKit
import Testing

@testable import Voxxloop

@MainActor
struct ContextTests {
    @Test func emptySourcesAreDropped() {
        let context = CapturedContext.make(selection: "  \n", clipboard: nil)
        #expect(context.isEmpty)
        #expect(context == .empty)
    }

    @Test func longTextIsCutAndSaysSo() {
        let long = String(repeating: "a", count: CapturedContext.maxLength + 10)
        let context = CapturedContext.make(selection: long, clipboard: "short")
        #expect(context.selection?.count == CapturedContext.maxLength)
        #expect(context.clipboard == "short")
        #expect(context.wasShortened)
        #expect(OverlayLabel.contextText(context).contains("shortened") || Locale.current.language.languageCode != "en")
    }

    @Test func clipboardIdenticalToTheSelectionIsSentOnce() {
        let context = CapturedContext.make(selection: "Same text", clipboard: " Same text\n")
        #expect(context.clipboard == nil)
        #expect(context.characterCount == 9)
    }

    @Test func plainClipboardTextIsRead() {
        let pasteboard = NSPasteboard(name: .init("ContextTests-\(UUID())"))
        defer { pasteboard.releaseGlobally() }
        pasteboard.clearContents()
        pasteboard.setString("Meeting notes", forType: .string)
        #expect(ClipboardReader.text(on: pasteboard) == "Meeting notes")
    }

    @Test(arguments: [ClipboardReader.concealedType, PasteboardSnapshot.transientType])
    func passwordsAndTransientTextAreNeverRead(_ marker: NSPasteboard.PasteboardType) {
        let pasteboard = NSPasteboard(name: .init("ContextTests-\(UUID())"))
        defer { pasteboard.releaseGlobally() }
        pasteboard.clearContents()
        let item = NSPasteboardItem()
        item.setString("hunter2", forType: .string)
        item.setData(Data(), forType: marker)
        pasteboard.writeObjects([item])
        #expect(ClipboardReader.text(on: pasteboard) == nil)
    }

    @Test func selectionIsUsedByDefaultAndTheClipboardIsNot() {
        let defaults = UserDefaults(suiteName: "ContextTests-\(UUID())") ?? .standard
        let settings = ContextSettings(defaults: defaults)
        #expect(settings.options == ContextOptions(useSelection: true, useClipboard: false))
        settings.useSelection = false
        #expect(!ContextSettings(defaults: defaults).useSelection)
    }

    @Test func writingIsShownAsSuch() {
        #expect(OverlayLabel.text(for: .writing, mode: .email) != nil)
        #expect(OverlayLabel.text(for: .writing, mode: .email) != Mode.email.name)
    }

    // MARK: Selections outside text fields

    @Test(arguments: ["AXTextField", "AXTextArea", "AXComboBox"])
    func aTextFieldThatReportsNoSelectionIsBelieved(_ role: String) {
        // Some apps copy the whole line on Cmd+C when nothing is selected.
        #expect(SelectionReader.emptySelection(role: role) == .text(""))
    }

    @Test(arguments: ["AXWebArea", "AXStaticText", "AXGroup", nil] as [String?])
    func elsewhereNoReportedSelectionSaysLittleSoItIsCopied(_ role: String?) {
        // A web page reports none although text on it is selected.
        #expect(SelectionReader.emptySelection(role: role) == .notReported)
    }
}
