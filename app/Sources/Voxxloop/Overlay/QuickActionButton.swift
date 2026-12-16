import SwiftUI

/// A button in the capsule after a quick action or a dictation.
enum QuickActionButton: Equatable, Sendable, CaseIterable, Identifiable {
    case undo, redo, again, correct, changes

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .undo: "Undo"
        case .redo: "Redo"
        case .again: "Again"
        case .correct: "Correct"
        case .changes: "Changes"
        }
    }
}
