import SwiftUI

/// A section of a glass page, built like `Section`: an optional header, the rows in a
/// card, an optional footer. A `LabeledContent`, a `Toggle` and a `GlassPicker` are rows
/// by themselves; anything else becomes one with `glassRow()`.
struct GlassSection<Header: View, Content: View, Footer: View>: View {
    private let header: Header
    private let content: Content
    private let footer: Footer

    init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header, @ViewBuilder footer: () -> Footer) {
        self.header = header()
        self.content = content()
        self.footer = footer()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GlassColor.secondaryText)
                .padding(.horizontal, 4)
            VStack(spacing: 0) {
                content
            }
            // Every row draws a line above itself; the first one's is cut off.
            .padding(.top, -GlassRow.lineWidth)
            .clipShape(RoundedRectangle(cornerRadius: GlassCard.cornerRadius, style: .continuous))
            .glassCard()
            .labeledContentStyle(GlassRowLabeledContentStyle())
            .toggleStyle(GlassToggleStyle())
            footer
                .padding(.horizontal, 4)
        }
    }
}

extension GlassSection where Header == EmptyView, Footer == EmptyView {
    init(@ViewBuilder content: () -> Content) {
        self.init(content: content, header: { EmptyView() }, footer: { EmptyView() })
    }
}

extension GlassSection where Header == EmptyView {
    init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.init(content: content, header: { EmptyView() }, footer: footer)
    }
}

extension GlassSection where Footer == EmptyView {
    init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header) {
        self.init(content: content, header: header, footer: { EmptyView() })
    }
}

extension GlassSection where Header == Text, Footer == EmptyView {
    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(content: content, header: { Text(title) }, footer: { EmptyView() })
    }
}
