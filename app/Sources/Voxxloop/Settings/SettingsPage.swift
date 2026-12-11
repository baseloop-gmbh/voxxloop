import SwiftUI

/// The one size every settings tab has, so the window does not jump between tabs.
/// Longer tabs scroll.
enum SettingsPage {
    static let width: CGFloat = 680
    static let height: CGFloat = 560
}

extension View {
    func settingsPage() -> some View {
        frame(width: SettingsPage.width, height: SettingsPage.height)
    }
}
