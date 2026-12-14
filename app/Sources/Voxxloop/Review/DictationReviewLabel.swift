import Foundation

/// The text, the buttons and the keys of the capsule after a cleaned-up dictation.
enum DictationReviewLabel {
    static func text(for state: DictationReviewState) -> String? {
        switch state {
        case .idle:
            nil
        case .cleaned, .exchanging(for: .cleaned):
            String(localized: "Cleaned up")
        case .spoken, .exchanging(for: .spoken):
            String(localized: "Inserted as spoken")
        case .shown:
            String(localized: "Last dictation")
        case .unchanged:
            String(localized: "Cleanup changed nothing")
        case .notice(let message), .failed(let message):
            message
        }
    }

    /// - Parameter canExchange: Whether the app can take the text back.
    static func buttons(for state: DictationReviewState, canExchange: Bool) -> [QuickActionButton] {
        switch state {
        case .cleaned: canExchange ? [.undo, .changes] : [.changes]
        case .spoken: canExchange ? [.redo] : []
        case .idle, .exchanging, .shown, .unchanged, .notice, .failed: []
        }
    }

    /// The same keys as after a quick action. Escape is taken only while the card is
    /// open; next to the plain capsule it belongs to the app.
    static func keys(for state: DictationReviewState, canExchange: Bool, showsChanges: Bool) -> Set<QuickActionKey> {
        var keys: Set<QuickActionKey> = []
        for button in buttons(for: state, canExchange: canExchange) {
            switch button {
            case .undo: keys.insert(.undo)
            case .redo: keys.insert(.redo)
            case .changes: keys.insert(.changes)
            case .again: break
            }
        }
        if showsChanges {
            keys.insert(.escape)
        }
        return keys
    }
}
