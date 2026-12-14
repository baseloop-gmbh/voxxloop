import Foundation

/// The text and the buttons of the capsule for each state of a quick action.
enum QuickActionLabel {
    /// Where the selected text is processed, shown while Claude works on it.
    static var processor: String { String(localized: "Anthropic API") }

    static func text(for state: QuickActionState, session: QuickActionSession?) -> String? {
        switch state {
        case .idle:
            return nil
        case .choosing:
            return String(localized: "↑↓ to choose · ↩ to run · Esc to close")
        case .running, .inserting:
            guard let session else { return nil }
            return ([session.action.name] + [session.direction?.label].compactMap { $0 } + [processor])
                .joined(separator: " · ")
        case .preview:
            guard let session else { return nil }
            if let message = session.message { return message }
            return session.versions.count > 1
                ? String(localized: "\(session.versions.count) versions · \(processor)")
                : String(localized: "Preview · Nothing changed yet")
        case .listening:
            return String(localized: "Refine · Say what to change")
        case .done(let outcome):
            let translated = session?.appliedVersion?.action.isTranslation ?? false
            switch outcome {
            case .replaced:
                return translated ? String(localized: "Translated") : String(localized: "Text replaced")
            case .insertedAfter:
                return String(localized: "Inserted after the selection")
            case .copied:
                return translated
                    ? String(localized: "Translation copied · ⌘V to paste")
                    : String(localized: "Result copied · ⌘V to paste")
            }
        case .undone:
            return String(localized: "Original text restored")
        case .notice(let message), .failed(let message):
            return message
        }
    }

    static func buttons(for state: QuickActionState) -> [QuickActionButton] {
        switch state {
        case .done(.replaced): [.undo, .again, .changes]
        case .done(.insertedAfter): [.undo, .again]
        case .done(.copied): [.again]
        case .undone: [.redo]
        case .idle, .choosing, .running, .preview, .listening, .inserting, .notice, .failed: []
        }
    }

    /// The name of a version on its chip: "1 Translate", "2 Again", "3 Refine: more casual".
    static func chip(for version: QuickActionVersion) -> String {
        switch version.origin {
        case .action:
            return "\(version.id) \(version.action.name)"
        case .again:
            return String(localized: "\(version.id) Again")
        case .refinement(let correction):
            let words = correction.trimmingCharacters(in: .whitespacesAndNewlines)
            let short = words.count > 24 ? String(words.prefix(24)) + "…" : words
            return String(localized: "\(version.id) Refine: \(short)")
        }
    }
}
