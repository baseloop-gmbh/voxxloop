import AppKit
import SwiftUI
import Testing

@testable import Voxxloop

/// Renders the overlay glow over a light and a dark backdrop to PNG files for a visual
/// check. Runs only with `make snapshots`, which sets SNAPSHOT_DIR.
@MainActor
struct OverlaySnapshotTests {
    private nonisolated static let directory = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"]

    private static let cases: [(name: String, phase: OverlayPhase, level: Double, label: String?)] = [
        ("listening-quiet", .listening, 0.05, nil),
        ("listening-loud", .listening, 0.85, nil),
        ("listening-terminal", .listening, 0.4, Mode.terminal.name),
        ("processing", .processing, 0, nil),
        ("writing", .processing, 0, "Writing… · Anthropic API"),
        ("failed", .failed, 0, TextInserterError.secureInput.errorDescription),
        // The longest one, in German.
        (
            "failed-offer", .failed, 0,
            "Die Aufnahme konnte nicht transkribiert werden. Mit „Audio behalten“ unter Einstellungen > Verlauf kannst du es nächstes Mal erneut versuchen."
        ),
    ]

    @Test(.enabled(if: directory != nil), arguments: [false, true])
    func rendersOverlay(dark: Bool) async throws {
        let directory = try #require(Self.directory)
        let size = NSSize(width: 1200, height: OverlayPresenter.height)

        for snapshot in Self.cases {
            let view = ZStack(alignment: .bottom) {
                (dark ? Color(white: 0.12) : Color(white: 0.96))
                OverlayGlow(phase: snapshot.phase, level: snapshot.level, time: 0.8)
                if let label = snapshot.label {
                    OverlayLabelView(text: label, phase: snapshot.phase).padding(.bottom, 28)
                }
            }
            .frame(width: size.width, height: size.height)
            .environment(\.colorScheme, dark ? .dark : .light)

            // ImageRenderer, unlike cacheDisplay, includes the blur.
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            let image = try #require(renderer.nsImage)
            let tiff = try #require(image.tiffRepresentation)
            let png = try #require(NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]))
            let name = "overlay-\(snapshot.name)-\(dark ? "dark" : "light").png"
            try png.write(to: URL(filePath: directory).appending(path: name))
        }
    }

    /// The capsule and the cards of a quick action over a light and a dark backdrop.
    @Test(.enabled(if: directory != nil), arguments: [NSAppearance.Name.aqua, .darkAqua])
    func rendersQuickActions(_ appearance: NSAppearance.Name) async throws {
        let directory = try #require(Self.directory)
        let translate = QuickAction.translate
        let direction = TranslationDirection(source: "de", target: "en", languages: ["de", "en"])
        let german =
            "Hallo zusammen, das Meeting verschiebt sich auf Montag um 10 Uhr. Bitte gebt kurz Bescheid, ob das passt."
        let english =
            "Hi everyone, the meeting is moving to Monday at 10 am. Please let me know briefly whether that works."
        var translated = QuickActionSession(action: translate, direction: direction, original: german)
        translated.versions = [
            QuickActionVersion(id: 1, action: translate, direction: direction, origin: .action, text: english),
            QuickActionVersion(id: 2, action: translate, direction: direction, origin: .again, text: english),
            QuickActionVersion(
                id: 3, action: translate, direction: direction, origin: .refinement("lockerer"),
                text: "Hey all, the meeting moves to Monday at 10. Shout if that doesn't work."),
        ]
        translated.shown = 2
        let fixed = QuickActionVersion(
            id: 1, action: .fixSpelling, direction: nil, origin: .action,
            text: "Dear all, the meeting has moved to Monday at 10 o'clock. Please let me know if that suits you.")
        let misspelled =
            "Dear all, the meeting is moved to monday at 10 o clock. Please let me know if that suites you."

        var views: [(String, AnyView)] = [
            (
                "running",
                AnyView(QuickActionCapsuleView(text: "Translate · Deutsch → English · Anthropic API", isBusy: true))
            ),
            (
                "done",
                AnyView(QuickActionCapsuleView(text: "Translated", buttons: [.undo, .again, .changes]))
            ),
            (
                "undone",
                AnyView(QuickActionCapsuleView(text: "Original text restored", buttons: [.redo]))
            ),
            (
                "preview",
                AnyView(
                    VStack(spacing: 10) {
                        QuickActionPreviewCard(session: translated)
                        QuickActionCapsuleView(text: "3 versions · Anthropic API", showsOrb: false)
                    })
            ),
            (
                "refine",
                AnyView(
                    VStack(spacing: 10) {
                        QuickActionPreviewCard(session: translated, isListening: true)
                        QuickActionCapsuleView(text: "Refine · Say what to change", showsOrb: false)
                    })
            ),
            (
                "changes",
                AnyView(
                    VStack(spacing: 10) {
                        ChangesCard(name: fixed.action.name, before: misspelled, after: fixed.text)
                        QuickActionCapsuleView(
                            text: "Text replaced", buttons: [.undo, .again, .changes], card: .changes,
                            showsOrb: false)
                    })
            ),
            (
                "changes-translation",
                AnyView(
                    ChangesCard(
                        name: translate.name, detail: direction.label, before: german, after: english,
                        isTranslation: true))
            ),
            (
                "again-menu",
                AnyView(
                    VStack(spacing: 10) {
                        QuickActionListCard(
                            actions: QuickAction.samples, header: "Run on the original", showsKeys: false)
                        QuickActionCapsuleView(
                            text: "Translated", buttons: [.undo, .again, .changes], card: .againMenu)
                    })
            ),
        ]
        views.append(
            (
                "list",
                AnyView(
                    VStack(spacing: 10) {
                        QuickActionListCard(actions: ActionLibrary.bundled.initialActions, highlighted: 0)
                        QuickActionCapsuleView(text: "↑↓ to choose · ↩ to run · Esc to close")
                    })
            ))
        try await render(views, prefix: "quickaction", appearance: appearance, directory: directory)
    }

    /// The capsule and the changes after a cleaned-up dictation.
    @Test(.enabled(if: directory != nil), arguments: [NSAppearance.Name.aqua, .darkAqua])
    func rendersDictationReview(_ appearance: NSAppearance.Name) async throws {
        let directory = try #require(Self.directory)
        let cleaned = InsertedDictation(
            text:
                "Ich bin nicht damit einverstanden, dass wir das Release auf Montag verschieben. Lass uns morgen kurz dazu sprechen.",
            transcript:
                "Also ich bin, äh, nicht damit einverstanden, dass wir das Release auf Montag verschieben, lass uns morgen kurz dazu sprechen",
            modeName: "Message", insertion: .pasted)
        let translated = InsertedDictation(
            text: "I do not agree with moving the release to Monday. Let's talk about it briefly tomorrow.",
            transcript: cleaned.transcript, modeName: "Email", insertion: .pasted)
        let correction = DictationChanges(
            isCorrection: true, before: cleaned.text,
            after: cleaned.text.replacingOccurrences(of: "Montag", with: "Dienstag"), modeName: "Message")
        let cleanup = try #require(DictationChanges(cleanupOf: cleaned))
        let translation = try #require(DictationChanges(cleanupOf: translated))
        let views: [(String, AnyView)] = [
            (
                "cleaned",
                AnyView(QuickActionCapsuleView(text: "Cleaned up", buttons: [.undo, .correct, .changes]))
            ),
            ("inserted", AnyView(QuickActionCapsuleView(text: "Inserted", buttons: [.correct]))),
            (
                "listening",
                AnyView(
                    QuickActionCapsuleView(
                        text: "Correct · Say what to change", buttons: [.correct], isListening: true))
            ),
            ("correcting", AnyView(QuickActionCapsuleView(text: "Correcting · Anthropic API", isBusy: true))),
            (
                "corrected",
                AnyView(
                    VStack(spacing: 10) {
                        DictationChangesCard(changes: correction)
                        QuickActionCapsuleView(
                            text: "Corrected", buttons: [.undo, .correct, .changes], card: .changes, showsOrb: false)
                    })
            ),
            (
                "german-all-buttons",
                AnyView(
                    QuickActionCapsuleView(text: "Bereinigt", buttons: [.undo, .redo, .correct, .changes])
                        .environment(\.locale, Locale(identifier: "de")))
            ),
            (
                "correction-failed",
                AnyView(
                    QuickActionCapsuleView(
                        text: "No connection to Claude. Your text is unchanged.",
                        buttons: [.undo, .correct, .changes]))
            ),
            (
                "spoken",
                AnyView(QuickActionCapsuleView(text: "Inserted as spoken", buttons: [.redo]))
            ),
            (
                "changes",
                AnyView(
                    VStack(spacing: 10) {
                        DictationChangesCard(changes: cleanup)
                        QuickActionCapsuleView(
                            text: "Cleaned up", buttons: [.undo, .correct, .changes], card: .changes, showsOrb: false)
                    })
            ),
            (
                "changes-other-language",
                AnyView(
                    VStack(spacing: 10) {
                        DictationChangesCard(changes: translation)
                        QuickActionCapsuleView(text: "Last dictation")
                    })
            ),
        ]
        try await render(views, prefix: "review", appearance: appearance, directory: directory)
    }

    private func render(
        _ views: [(String, AnyView)], prefix: String, appearance: NSAppearance.Name, directory: String
    ) async throws {
        for (name, view) in views {
            let content = view.padding(24).fixedSize()
                .background(appearance == .darkAqua ? Color(white: 0.12) : Color(white: 0.96))
            let hosting = NSHostingView(rootView: content)
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 600, height: 300), styleMask: [.borderless],
                backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: appearance)
            window.contentView = hosting
            window.setContentSize(hosting.fittingSize)
            hosting.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(300))

            let rep = try #require(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
            hosting.cacheDisplay(in: hosting.bounds, to: rep)
            let png = try #require(rep.representation(using: .png, properties: [:]))
            let suffix = appearance == .darkAqua ? "dark" : "light"
            try png.write(to: URL(filePath: directory).appending(path: "\(prefix)-\(name)-\(suffix).png"))
        }
    }

    /// The menu bar loop in its states, enlarged, on a light and a dark menu bar.
    @Test(.enabled(if: directory != nil))
    func rendersMenuBarLoop() throws {
        let directory = try #require(Self.directory)
        let states: [NSImage] = [
            MenuBarLoopImage.make(color: nil, opacity: 0.45),
            MenuBarLoopImage.make(color: BrandColor.blue),
            MenuBarLoopImage.make(
                color: BrandColor.blue.blended(withFraction: 0.5, of: BrandColor.brightBlue), glow: 0.5),
            MenuBarLoopImage.make(color: BrandColor.brightBlue, glow: 1),
        ]
        let scale: CGFloat = 8
        let cell = NSSize(width: MenuBarLoopImage.size.width * scale, height: MenuBarLoopImage.size.height * scale)
        let sheet = NSImage(size: NSSize(width: cell.width * 4, height: cell.height * 2), flipped: false) { _ in
            for (row, background) in [NSColor(white: 0.93, alpha: 1), NSColor(white: 0.16, alpha: 1)].enumerated() {
                background.setFill()
                NSRect(x: 0, y: CGFloat(row) * cell.height, width: cell.width * 4, height: cell.height).fill()
                for (column, image) in states.enumerated() {
                    let rect = NSRect(
                        x: CGFloat(column) * cell.width, y: CGFloat(row) * cell.height,
                        width: cell.width, height: cell.height)
                    if image.isTemplate {
                        // What the menu bar does with a template image.
                        let tinted = NSImage(size: image.size, flipped: false) { bounds in
                            image.draw(in: bounds)
                            (row == 0 ? NSColor.black : NSColor.white).set()
                            bounds.fill(using: .sourceAtop)
                            return true
                        }
                        tinted.draw(in: rect)
                    } else {
                        image.draw(in: rect)
                    }
                }
            }
            return true
        }
        let tiff = try #require(sheet.tiffRepresentation)
        let png = try #require(NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]))
        try png.write(to: URL(filePath: directory).appending(path: "menubar-loop.png"))
    }
}
