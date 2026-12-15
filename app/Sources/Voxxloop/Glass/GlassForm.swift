import SwiftUI

/// A column of glass sections with the look of their controls: the body of a settings
/// page, which scrolls when it is longer than the page.
struct GlassForm<Content: View>: View {
    /// The distance between two sections.
    static var spacing: CGFloat { 18 }

    private let scrolls: Bool
    private let insets: EdgeInsets
    private let content: Content

    /// - Parameter scrolls: Whether the sections scroll, or stand as tall as they are.
    /// - Parameter insets: What is kept free around the sections.
    init(scrolls: Bool = true, insets: EdgeInsets = SettingsPage.insets, @ViewBuilder content: () -> Content) {
        self.scrolls = scrolls
        self.insets = insets
        self.content = content()
    }

    var body: some View {
        Group {
            if scrolls {
                ScrollView {
                    sections.padding(insets)
                }
                .scrollBounceBehavior(.basedOnSize)
            } else {
                sections.padding(insets)
            }
        }
        .buttonStyle(GlassButtonStyle())
        .foregroundStyle(GlassColor.text)
        .tint(GlassColor.blue)
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
