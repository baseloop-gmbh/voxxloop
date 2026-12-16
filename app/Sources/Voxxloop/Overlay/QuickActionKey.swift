import KeyboardShortcuts

/// The keys that work while the overlay of a quick action or of the last dictation is open,
/// next to its buttons.
/// They are taken from the frontmost app only for that time. The keys of the action list
/// are not among them, see `SystemActionListKeys`.
enum QuickActionKey: CaseIterable, Sendable {
    case undo, redo, again, changes, correct, apply, escape

    var shortcut: KeyboardShortcuts.Shortcut {
        switch self {
        case .undo: .init(.z, modifiers: [.control, .option])
        case .redo: .init(.z, modifiers: [.control, .option, .shift])
        case .again: .init(.r, modifiers: [.control, .option])
        case .changes: .init(.d, modifiers: [.control, .option])
        // Two keys, as the quick action key: it is meant to be used often.
        case .correct: .init(.c, modifiers: [.option])
        case .apply: .init(.return, modifiers: [.control, .option])
        case .escape: .init(.escape)
        }
    }

    /// The keys for a state. Escape is taken only while there is something to stop or
    /// to close; next to a plain capsule it belongs to the app.
    static func keys(for state: QuickActionState, card: QuickActionCard?) -> Set<QuickActionKey> {
        var keys: Set<QuickActionKey>
        switch state {
        case .idle, .choosing, .inserting, .listening, .notice, .failed:
            keys = []
        case .running:
            keys = [.escape]
        case .preview:
            keys = [.apply, .again, .escape]
        case .done(.replaced):
            keys = [.undo, .again, .changes]
        case .done(.insertedAfter):
            keys = [.undo, .again]
        case .done(.copied):
            keys = [.again]
        case .undone:
            keys = [.redo, .again]
        }
        if card != nil {
            keys.insert(.escape)
        }
        return keys
    }

    /// Whether a shortcut is one of these, so no action and not the quick action key can
    /// be given it.
    static func isReserved(_ shortcut: KeyboardShortcuts.Shortcut) -> Bool {
        allCases.contains { $0.shortcut == shortcut }
    }
}
