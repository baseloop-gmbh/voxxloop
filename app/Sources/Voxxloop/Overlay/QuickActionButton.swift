import SwiftUI

/// A button in the capsule after a quick action.
enum QuickActionButton: Equatable, Sendable, CaseIterable, Identifiable {
    case undo, redo, again, changes

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .undo: "Undo"
        case .redo: "Redo"
        case .again: "Again"
        case .changes: "Changes"
        }
    }
}
