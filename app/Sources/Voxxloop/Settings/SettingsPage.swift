import SwiftUI

/// The one size every settings tab has, so the window does not jump between tabs.
/// Longer tabs scroll.
enum SettingsPage {
    static let width: CGFloat = 680
    static let height: CGFloat = 560
    /// What a grouped form keeps free around its sections.
    static let margin: CGFloat = 20
    /// The distance between two sections of a grouped form that follow each other
    /// without a header or footer.
    static let sectionSpacing: CGFloat = 10
    /// How far the text of a row stands in from the edge of its section. The page title
    /// stands on the same line.
    static let rowInset: CGFloat = 10
    /// The height of a row with one line of text in a section.
    static let rowHeight: CGFloat = 36
}

extension View {
    func settingsPage() -> some View {
        frame(width: SettingsPage.width, height: SettingsPage.height)
    }
}
