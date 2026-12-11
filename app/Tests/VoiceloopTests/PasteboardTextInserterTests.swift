import AppKit
import Testing

@testable import Voiceloop

@MainActor
struct PasteboardTextInserterTests {
    private static let customType = NSPasteboard.PasteboardType("de.baseloop.voiceloop.tests.custom")

    /// A private pasteboard per test, so the user's clipboard is never touched.
    private func withPasteboard(_ body: (NSPasteboard) async throws -> Void) async rethrows {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        try await body(pasteboard)
    }

    private func writePrevious(to pasteboard: NSPasteboard) {
        let item = NSPasteboardItem()
        item.setString("previous", forType: .string)
        item.setData(Data([1, 2, 3]), forType: Self.customType)
        pasteboard.clearContents()
        pasteboard.writeObjects([item])
    }

    @Test func pastesTheTextMarkedTransientAndRestoresThePreviousContent() async throws {
        try await withPasteboard { pasteboard in
            writePrevious(to: pasteboard)
            var seenAtPaste: (text: String?, transient: Bool)?
            let inserter = PasteboardTextInserter(
                pasteboard: pasteboard,
                restoreDelay: .zero,
                isAccessibilityGranted: { true },
                postPaste: {
                    seenAtPaste = (
                        pasteboard.string(forType: .string),
                        pasteboard.types?.contains(PasteboardSnapshot.transientType) == true
                    )
                    return true
                }
            )

            try await inserter.insert("Hello")

            #expect(seenAtPaste?.text == "Hello")
            #expect(seenAtPaste?.transient == true)
            #expect(pasteboard.string(forType: .string) == "previous")
            #expect(pasteboard.data(forType: Self.customType) == Data([1, 2, 3]))
        }
    }

    @Test func keepsWhatTheUserCopiedDuringInsertion() async throws {
        try await withPasteboard { pasteboard in
            writePrevious(to: pasteboard)
            let inserter = PasteboardTextInserter(
                pasteboard: pasteboard,
                restoreDelay: .zero,
                isAccessibilityGranted: { true },
                postPaste: {
                    pasteboard.clearContents()
                    pasteboard.setString("copied meanwhile", forType: .string)
                    return true
                }
            )

            try await inserter.insert("Hello")

            #expect(pasteboard.string(forType: .string) == "copied meanwhile")
        }
    }

    @Test func withoutAccessibilityLeavesTheTextOnThePasteboard() async {
        await withPasteboard { pasteboard in
            writePrevious(to: pasteboard)
            var pasted = false
            let inserter = PasteboardTextInserter(
                pasteboard: pasteboard,
                restoreDelay: .zero,
                isAccessibilityGranted: { false },
                postPaste: {
                    pasted = true
                    return true
                }
            )

            await #expect(throws: TextInserterError.accessibilityNotGranted) {
                try await inserter.insert("Hello")
            }
            #expect(!pasted)
            #expect(pasteboard.string(forType: .string) == "Hello")
            #expect(pasteboard.types?.contains(PasteboardSnapshot.transientType) == false)
        }
    }

    @Test func failedPasteRestoresThePreviousContent() async {
        await withPasteboard { pasteboard in
            writePrevious(to: pasteboard)
            let inserter = PasteboardTextInserter(
                pasteboard: pasteboard,
                restoreDelay: .zero,
                isAccessibilityGranted: { true },
                postPaste: { false }
            )

            await #expect(throws: TextInserterError.pasteFailed) {
                try await inserter.insert("Hello")
            }
            #expect(pasteboard.string(forType: .string) == "previous")
        }
    }

    @Test func emptyPasteboardStaysEmpty() async throws {
        try await withPasteboard { pasteboard in
            pasteboard.clearContents()
            let inserter = PasteboardTextInserter(
                pasteboard: pasteboard,
                restoreDelay: .zero,
                isAccessibilityGranted: { true },
                postPaste: { true }
            )

            try await inserter.insert("Hello")

            #expect(pasteboard.pasteboardItems?.isEmpty ?? true)
        }
    }
}
