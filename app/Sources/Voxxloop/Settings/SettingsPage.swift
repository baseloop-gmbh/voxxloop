import SwiftUI

/// The one size every settings tab has, so the window does not jump between tabs.
/// Longer tabs scroll.
enum SettingsPage {
    static let width: CGFloat = 666
    static let height: CGFloat = 574
    /// What a page keeps free to the left and the right of its sections.
    static let margin: CGFloat = 28
    /// What a page keeps free around its sections.
    static let insets = EdgeInsets(top: 10, leading: margin, bottom: 24, trailing: margin)
    /// The same around the detail area of a page with a list, which the list borders.
    static let detailInsets = EdgeInsets(top: 10, leading: 0, bottom: 24, trailing: margin)
    /// The distance between the list and the detail area of a page that has both.
    static let listSpacing: CGFloat = 14
}

extension View {
    func settingsPage() -> some View {
        frame(width: SettingsPage.width, height: SettingsPage.height)
    }
}
