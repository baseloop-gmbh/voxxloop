import Foundation

/// The text, the buttons and the keys of the capsule after a dictation.
enum DictationReviewLabel {
    /// - Parameter message: Why the last correction left the text as it is, shown in place
    ///   of what is in the app.
    static func text(for state: DictationReviewState, message: String? = nil) -> String? {
        if state.isResting, let message { return message }
        return switch state {
        case .idle:
            nil
        case .inserted:
            String(localized: "Inserted")
        case .cleaned, .exchanging(for: .cleaned):
            String(localized: "Cleaned up")
        case .spoken, .exchanging(for: .spoken):
            String(localized: "Inserted as spoken")
        case .listening:
            String(localized: "Correct · Say what to change")
        case .correcting:
            String(localized: "Correcting · \(CleanupBackend.claude.location)")
        case .corrected, .exchanging(for: .corrected):
            String(localized: "Corrected")
        case .shown:
            String(localized: "Last dictation")
        case .unchanged:
            String(localized: "Cleanup changed nothing")
        case .notice(let message), .failed(let message):
            message
        }
    }

    /// - Parameters:
    ///   - canExchange: Whether the app can take the text back.
    ///   - canRedo: Whether a later version was taken back.
    ///   - canCorrect: Whether Claude can be asked to correct the dictation.
    static func buttons(
        for state: DictationReviewState, canExchange: Bool, canRedo: Bool = false, canCorrect: Bool = false
    ) -> [QuickActionButton] {
        let redo: [QuickActionButton] = canExchange && canRedo ? [.redo] : []
        let correct: [QuickActionButton] = canExchange && canCorrect ? [.correct] : []
        return switch state {
        case .cleaned, .corrected: (canExchange ? [.undo] : []) + redo + correct + [.changes]
        case .spoken: redo + correct
        case .inserted, .unchanged: correct
        // Ends the recording, as the dictation key does.
        case .listening: [.correct]
        case .idle, .exchanging, .correcting, .shown, .notice, .failed: []
        }
    }

    /// The same keys as after a quick action. Escape is taken only while the card is open
    /// or a correction is under way; next to the plain capsule it belongs to the app.
    static func keys(for state: DictationReviewState, buttons: [QuickActionButton], showsChanges: Bool)
        -> Set<QuickActionKey>
    {
        var keys: Set<QuickActionKey> = []
        for button in buttons {
            switch button {
            case .undo: keys.insert(.undo)
            case .redo: keys.insert(.redo)
            case .changes: keys.insert(.changes)
            case .correct: keys.insert(.correct)
            case .again: break
            }
        }
        // While a correction is recorded, Escape is taken as for every recording.
        if showsChanges || state == .correcting {
            keys.insert(.escape)
        }
        return keys
    }
}
