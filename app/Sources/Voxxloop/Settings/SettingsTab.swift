import SwiftUI

/// The pages of the settings window, in sidebar order.
enum SettingsTab: String, CaseIterable, Identifiable, Sendable {
    case general, modes, quickActions, vocabulary, cleanup, speechModel, history

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .general: "General"
        case .modes: "Modes"
        case .quickActions: "Quick Actions"
        case .vocabulary: "Vocabulary"
        case .cleanup: "Cleanup"
        case .speechModel: "Speech Model"
        case .history: "History"
        }
    }

    var symbol: String {
        switch self {
        case .general: "slider.horizontal.3"
        case .modes: "square.2.layers.3d"
        case .quickActions: "bolt"
        case .vocabulary: "character.book.closed"
        case .cleanup: "text.badge.checkmark"
        case .speechModel: "waveform"
        case .history: "clock.arrow.circlepath"
        }
    }
}
